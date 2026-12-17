# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""CPU-only contract tests. No provider actions, CUDA access or network."""

from contextlib import redirect_stdout
import copy
import io
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

import paper_reentry as paper

SHA = "e" * 40
GPU = "NVIDIA GeForce RTX 4090"
NOW = paper.broad.parse_utc("2026-12-17T06:00:00Z")
Error = paper.base.ReentryError


class PaperTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.args = SimpleNamespace(bundle="k40", out=self.root, only=[], source_sha=SHA, expected_gpu=GPU,
                                    json_source=self.root / "json", campaign_deadline_utc="2026-12-17T06:30:00Z",
                                    seal_deadline_utc="2026-12-17T06:38:00Z")
        self.plan = paper.plan(self.args)
        self.row = self.plan["executions"][0]
        self.folder = self.root / "rows" / self.row["row_id"]

    def experiment(self):
        with patch.object(paper.time, "time", return_value=NOW), patch.object(paper.time, "monotonic", return_value=100):
            return paper.PaperExperiment(self.args, self.plan)

    def test_cli_plans_and_legacy_isolation(self):
        seeds = []
        historical = paper.broad.load_manifest()
        for name, ids in (("k36", ["k36-span/audit", "k36-moat/audit", "k36-lower-moat/audit"]),
                          ("k40", ["k40-moat/audit"])):
            target = self.root / name
            with redirect_stdout(io.StringIO()) as out, patch.object(paper, "execute", side_effect=AssertionError):
                self.assertEqual(paper.main(["plan", "--bundle", name, "--out", str(target),
                    "--expected-gpu", GPU, "--source-sha", SHA, "--json-source", str(self.root / "json"),
                    "--campaign-deadline-utc", self.args.campaign_deadline_utc,
                    "--seal-deadline-utc", self.args.seal_deadline_utc]), 0)
            self.assertFalse(target.exists())
            plan = json.loads(out.getvalue())
            self.assertEqual(plan["initial_build_ks"], [int(name[1:])])
            self.assertEqual([r["row_id"] for r in plan["executions"]], ids)
            self.assertEqual(bool(plan["capture_commands"]), name == "k36")
            for row in plan["executions"]:
                cmd = row["command"]
                seeds.append(row["sample_seed"])
                self.assertEqual(cmd[cmd.index("--sample-seed")+1], str(seeds[-1]))
                self.assertEqual(cmd.count(paper.EXACT), 1)
                self.assertNotIn(paper.OVERRIDE, cmd)
                self.assertIn("--no-early-exit", cmd)
                self.assertEqual("--emit-span-cert" in cmd, row["expected"] == "SPANNING")
                self.assertEqual(cmd[cmd.index("--tile-sample-count")+1], "512")
        self.assertEqual(len(set(seeds)), 4)
        self.assertTrue(set(seeds).isdisjoint(r["sample_seed"] for r in historical["geometries"]))
        self.assertEqual(historical, paper.broad.load_manifest())
        old = next(r for r in paper.broad.schedule(historical) if r["k_sq"] == 40)
        self.assertIn(paper.OVERRIDE, paper.broad.command(self.root, old, historical))

    def test_only_and_deadlines(self):
        self.assertEqual(paper.manifest("k36", ["k36-lower-moat/audit"])["geometries"][0]["r_inner"], 72739560)
        for bad in (["k40-moat"], ["k36-span"] * 2, ["unknown"]):
            with self.assertRaises(Error):
                paper.manifest("k36", bad)
        for stamp in ("2026-12-17T06:30:00", "2026-12-17T06:39:00Z"):
            self.args.campaign_deadline_utc = stamp
            with self.assertRaises(Error):
                paper.plan(self.args)
        for stamp in (NOW, NOW + 57601):
            self.plan["deadlines"]["campaign_deadline_unix"] = stamp
            with self.assertRaises(Error):
                self.experiment()

    def test_deadlines_and_admission(self):
        e = self.experiment()
        self.assertEqual((e.kill_at, e.child_deadline, e.build_at, e.seal_at), (1900, 1895, 1000, 2380))
        with patch.object(paper.time, "monotonic", return_value=1100), patch.object(paper.time, "time", return_value=0), \
                patch.object(e, "process", side_effect=Error("intentional stop")) as process:
            with self.assertRaisesRegex(Error, "intentional stop"):
                e.queue()
        self.assertEqual(process.call_args.args[3:], (675, 1775))
        self.assertEqual(e.rows[0]["execution_status"], "FAILED")
        self.assertTrue((self.folder / "row.json").exists())
        with self.assertRaises(FileExistsError):
            e.queue()

    def test_no_time_for_checks(self):
        e = self.experiment()
        with patch.object(paper.time, "monotonic", return_value=1775), patch.object(e, "process") as process:
            with self.assertRaisesRegex(Error, "no time"):
                e.queue()
        process.assert_not_called()

    def test_smoke_cannot_override(self):
        experiment = self.experiment()
        with patch.object(paper.broad.Experiment, "process") as run:
            experiment.process(["campaign_main_cuda", paper.OVERRIDE], self.root, "diagnostic-smoke-k40", 30)
            self.assertEqual(run.call_args.args[0], ["campaign_main_cuda", paper.EXACT])
            with self.assertRaises(Error):
                experiment.process(["campaign_main_cuda", paper.OVERRIDE], self.root, "campaign", 30)
            self.assertEqual(run.call_count, 1)

    def test_exact_boundary(self):
        text = ("BZ_I: candidate_count=1 candidates=[731025012524989651]\n"
                "BZ_O: candidate_count=1 candidates=[731473325851695567]\n"
                "PASS: no Gaussian-prime norms found in BZ_I union BZ_O\n")
        self.assertNotIn("sqrt_k", paper.validate_boundary(text, self.row))
        for bad in (text.replace("9651", "9652"), text.replace("PASS", "FAIL"), text + text):
            with self.assertRaises(Error):
                paper.validate_boundary(bad, self.row)

    def test_profile_provenance_and_clean_gate(self):
        row = self.row
        paths = dict(span_cert_path="", sample_manifest_path=str(self.folder / "samples.manifest.json"),
                     tile_sample_path=str(self.folder / "samples.tiles.jsonl"))
        profile = dict(radii=paper.geometry(row), region="full-octant", command=row["command"], verdict="MOAT",
                       telemetry_level="audit", early_exit_enabled=False, early_exit_taken=False, artifacts=paths,
                       build=dict(commit=SHA, cuda_arch="sm_89", identity=f"campaign_main_cuda:{SHA}:sm_89"),
                       device=dict(name=GPU), tiles=dict(active=20, produced=20, ingested=20),
                       overflow_counters=dict(k1_cand_overflow_count=0, k4_prime_overflow_count=0,
                           k4_group_overflow_count=0, k5_port_overflow_count=0),
                       host_tileop_counters=dict(emitted_overflow_bit_count=0), bz=paper.expected_bz(row),
                       stats_v2=dict(**paths, telemetry_level="audit", sample_seed=row["sample_seed"],
                                     sample_target_count=512, tile_samples_written=512))
        def check(observed):
            paper.validate_profile(observed, row, row["command"], self.args, self.folder)
        check(profile)
        for key, field, value in [
            ("bz", "sqrt_k", 6), ("bz", "checked", 1), ("bz", "clean", False),
            ("bz", "override_used", True), ("bz", "bad_norm_count", False),
            ("bz", "bz_i_candidates", []), ("build", "commit", "0"*40),
            ("device", "name", "other"), ("tiles", "produced", 19),
            ("overflow_counters", "k4_prime_overflow_count", False),
            ("stats_v2", "sample_seed", 42), ("stats_v2", "tile_samples_written", 511),
        ]:
            mutated = copy.deepcopy(profile)
            mutated[key][field] = value
            with self.assertRaises(Error):
                check(mutated)

    @unittest.skipUnless(shutil.which("c++"), "requires a host C++17 compiler")
    def test_audit_rank_spread(self):
        cuda = paper.ROOT / "tiles-maxxing/cuda-campaign-v2-sqrt-36"
        binary = self.root / "rank"
        subprocess.run(["c++", "-std=c++17", "-O2", "-I", cuda / "include",
                        cuda / "tests/test_sample_rank.cpp", "-o", binary], check=True)
        subprocess.run([binary], check=True, capture_output=True)

    def test_wrong_sample_or_stale_manifest(self):
        path = self.root / "samples.jsonl"
        identity = dict(**paper.geometry(self.row), region="full-octant", schema_version=2,
                        telemetry_level="audit", claim_id="k40-r855000001-w262144")
        seed = self.row["sample_seed"]
        plan = dict(seed=seed, target_count=512, rank_algorithm="tile-rank-v2")
        manifest = dict(**identity, seed=seed, target_tile_samples=512, sample_count=512,
                        sample_plan=dict(**plan, emitted_count=512), artifacts=dict(tile_sample_path=str(path)))
        samples = [dict(**identity, sample_plan=plan, tile=dict(i=i, j=100)) for i in range(512)]
        def write(rows):
            path.write_text("".join(json.dumps(row) + "\n" for row in rows))
        write(samples)
        paper.validate_samples(self.row, manifest, path)
        with self.assertRaises(Error):
            paper.validate_samples(self.row, {**manifest, "seed": 1}, path)
        stale = copy.deepcopy(manifest)
        del stale["sample_plan"]["rank_algorithm"]
        with self.assertRaises(Error):
            paper.validate_samples(self.row, stale, path)
        for bad in (samples[:-1], [samples[1]] + samples[1:],
                    [dict(samples[0], sample_plan=dict(plan, rank_algorithm="old"))] + samples[1:],
                    [dict(samples[0], sample_plan=dict(plan, seed=42))] + samples[1:],
                    [dict(samples[0], r_outer=855262144)] + samples[1:]):
            write(bad)
            with self.assertRaises(Error):
                paper.validate_samples(self.row, manifest, path)

    def test_deterministic_seal(self):
        digests = []
        for parent in ("a", "b"):
            out = self.root / parent / "run"
            (out / "build-k40").mkdir(parents=True)
            (out / "build-k40/executable").write_bytes(b"excluded")
            (out / "result.json").write_bytes(b"{}")
            archive = paper.collect(out)
            with tarfile.open(archive) as sealed:
                self.assertEqual(sealed.getnames(), ["run/result.json", "run/SHA256SUMS"])
            digests.append(paper.base.digest(archive))
            with self.assertRaises(Error):
                paper.collect(out)
        self.assertEqual(digests[0], digests[1])

    def probe(self, *only):
        self.args.bundle, self.args.only = "probe36", only
        self.plan = paper.plan(self.args)
        return self.experiment()

    def test_probe_plan_is_separate_and_reproducible(self):
        self.probe()
        self.assertEqual(self.plan, paper.plan(self.args))
        self.assertEqual(self.plan["initial_build_ks"], [36])
        self.assertIn("cuda_tile_capture", self.plan["manifest"]["cuda_targets"])
        self.assertEqual(len(self.plan["capture_commands"]), 2)
        self.assertEqual(self.plan["manifest"]["kill_at_seconds"], 7200)
        self.assertEqual([r["id"] for r in self.plan["executions"]],
                         [f"cal36-w{w}" for w in range(15783, 15790)] + ["edge36-w32768"])
        geometries = {f"cal36-w{w}": (80000000, 80000000 + w) for w in range(15782, 15791)}
        geometries.update({"edge36-w32768": (66869528, 66902296), "edge36-w65536": (66869528, 66935064)})
        seeds = set()
        for name, (inner, outer) in geometries.items():
            self.probe(name + "/audit")
            row, = self.plan["executions"]
            self.assertEqual((row["k_sq"], row["r_inner"], row["r_outer"]), (36, inner, outer))
            self.assertIsNone(row["expected"])
            self.assertEqual(row["audit_cap"], 7200)
            self.assertEqual(paper.expected_bz(row)["bz_i_candidates"], [(inner + 6)**2 - 1, (inner + 6)**2])
            self.assertEqual(paper.expected_bz(row)["bz_o_candidates"], [(outer - 6)**2])
            cmd = row["command"]
            self.assertEqual(cmd.count(paper.IF_SPANNING), 1)
            self.assertNotIn("--emit-span-cert", cmd)
            self.assertEqual(cmd.count(paper.EXACT), 1)
            self.assertNotIn(paper.OVERRIDE, cmd)
            self.assertIn("--no-early-exit", cmd)
            self.assertEqual(cmd[cmd.index("--tile-sample-count") + 1], "512")
            self.assertEqual(cmd[cmd.index("--sample-seed") + 1], str(row["sample_seed"]))
            seeds.add(row["sample_seed"])
        self.assertEqual(len(seeds), len(geometries))
        self.assertTrue(seeds.isdisjoint(r["sample_seed"] for r in paper.manifest("k36")["geometries"]))
        self.plan["deadlines"]["campaign_deadline_unix"] = NOW + 7201
        with self.assertRaises(Error):
            self.experiment()
        for bad in (["k36-span"], ["edge36-w131072"], ["cal36-w15783", "cal36-w15783/audit"]):
            with self.assertRaises(Error):
                paper.manifest("probe36", bad)
        with self.assertRaises(Error):
            paper.manifest("k36", ["cal36-w15783"])

    def test_probe_missing_wrong_or_unexpected_certificate(self):
        row = paper.manifest("probe36")["geometries"][0]
        cert = self.root / "span-cert.json"
        self.assertIsNone(paper.probe_certificate(self.root, row, "MOAT"))
        with self.assertRaisesRegex(Error, "missing crossing"):
            paper.probe_certificate(self.root, row, "SPANNING")
        payload = dict(**paper.geometry(row), schema_version=1, region="full-octant", path=[dict(a=1, b=2)])
        for wrong in ({"r_inner": 0}, {"r_outer": 1}, {"k_sq": 40}, {"path": []}, {"region": "partial"}):
            paper.base.write(cert, {**payload, **wrong})
            with self.assertRaises(Error):
                paper.probe_certificate(self.root, row, "SPANNING")
        with self.assertRaisesRegex(Error, "unexpected certificate"):
            paper.probe_certificate(self.root, row, "MOAT")
        cert.unlink()
        cert.symlink_to(self.root / "missing")
        with self.assertRaisesRegex(Error, "symlink"):
            paper.probe_certificate(self.root, row, "MOAT")

    def replay32(self):
        self.args.bundle = "replay32"
        self.plan = paper.plan(self.args)
        return self.experiment()

    def test_replay32_fixed_sequence(self):
        self.replay32()
        self.assertEqual(self.plan["initial_build_ks"], [32])
        self.assertEqual(self.plan["capture_commands"], [])
        self.assertEqual(self.plan["manifest"]["kill_at_seconds"], 5400)
        self.assertEqual(self.plan["manifest"]["known_nonsquare_test_failures"], [])
        rows = self.plan["executions"]
        self.assertEqual([r["id"] for r in rows],
                         ["replay32-warmup", "replay32-run1", "replay32-run2", "replay32-run3"])
        self.assertEqual([r["sample_seed"] for r in rows],
                         [13971103112691592130, 4342401204238741835, 9262621938632954292, 2896008465357965691])
        for row in rows:
            self.assertEqual(paper.geometry(row), dict(k_sq=32, r_inner=101, r_outer=2823061, width=2822960))
            self.assertEqual(row["expected"], "MOAT")
            cmd = row["command"]
            self.assertEqual(cmd.count(paper.EXACT), 1)
            self.assertNotIn(paper.OVERRIDE, cmd)
            self.assertNotIn("--emit-span-cert", cmd)
            self.assertNotIn(paper.IF_SPANNING, cmd)
            self.assertIn("--no-early-exit", cmd)
            self.assertEqual(cmd[cmd.index("--tile-sample-count") + 1], "512")
            self.assertEqual(cmd[cmd.index("--sample-seed") + 1], str(row["sample_seed"]))
        self.plan["deadlines"]["campaign_deadline_unix"] = NOW + 5401
        with self.assertRaises(Error):
            self.experiment()
        with self.assertRaises(Error):
            paper.manifest("replay32", ["replay32-run1"])

    def test_replay32_nonsquare_checks(self):
        e = self.replay32()
        self.assertEqual(paper.replay32_bands(101, 2823061), ([11375], [7969641470464]))
        for inner, outer in [(100, 2823061), (101, 2823060), (101, 2823062)]:
            with self.assertRaises(Error):
                paper.replay32_bands(inner, outer)
        with patch.object(paper.broad.Experiment, "process") as run:
            e.process(["campaign_main_cuda", paper.OVERRIDE], self.root, "diagnostic-smoke-k32", 20)
            self.assertEqual(run.call_args.args[0], ["campaign_main_cuda", paper.EXACT])
            self.assertEqual(run.call_args.args[2], "exact-smoke-k32")
            with self.assertRaises(Error):
                e.process(["campaign_main_cuda", paper.OVERRIDE], self.root, "campaign", 20)

    def simulate_probe(self, experiment, verdicts, defect=None):
        """Simulate process boundaries while using the real profile, bundle and queue code."""
        pending = iter(verdicts)
        calls = []

        def process(cmd, folder, label, *_):
            row = next(r for r in self.plan["executions"] if folder == self.root / "rows" / r["row_id"])
            calls.append(label)
            text = ""
            if label == "campaign":
                verdict = next(pending)
                shape = paper.geometry(row)
                cert = folder / "span-cert.json"
                emit = verdict == "SPANNING" and paper.IF_SPANNING in cmd
                paths = dict(span_cert_path=str(cert) if emit else "",
                             sample_manifest_path=str(folder / "samples.manifest.json"),
                             tile_sample_path=str(folder / "samples.tiles.jsonl"))
                if defect == "path":
                    paths["span_cert_path"] = str(folder / "other.json")
                if emit:
                    paper.base.write(cert, dict(**shape, schema_version=1, region="full-octant",
                                               path=[dict(a=10, b=20)]))
                profile = dict(radii=shape, command=cmd, region="full-octant", verdict=verdict,
                               telemetry_level="audit", early_exit_enabled=False, early_exit_taken=False,
                               build=dict(commit=SHA, cuda_arch="sm_89", identity=f"campaign_main_cuda:{SHA}:sm_89"),
                               device=dict(name=GPU), tiles=dict(active=600, produced=600, ingested=600),
                               overflow_counters=dict(k1_cand_overflow_count=0, k4_prime_overflow_count=0,
                                                      k4_group_overflow_count=0, k5_port_overflow_count=0),
                               host_tileop_counters=dict(emitted_overflow_bit_count=0),
                               bz=paper.expected_bz(row), artifacts=paths,
                               stats_v2=dict(**paths, telemetry_level="audit", sample_seed=row["sample_seed"],
                                             sample_target_count=512, tile_samples_written=512))
                if shape["k_sq"] == 32:
                    profile.update(tiles=dict(active=47772405, produced=47772405, ingested=47772405,
                                              columns_ingested=7798), timings_seconds=dict(total=600.0),
                                   hashes=dict(grid_hash_schema="tower_table_v1", grid=paper.REPLAY32_GRID,
                                               grid_hash=paper.REPLAY32_GRID))
                    profile["stats_v2"]["geo_i_tiles"] = 1
                    if defect == "grid":
                        profile["tiles"]["columns_ingested"] -= 1
                    if defect == "timer":
                        profile["timings_seconds"]["total"] = 0
                paper.base.write(folder / "profile.json", profile)
                identity = dict(**shape, region="full-octant", schema_version=2, telemetry_level="audit",
                                claim_id=f"k{shape['k_sq']}-r{shape['r_inner']}-w{shape['width']}")
                sampling = dict(seed=row["sample_seed"], target_count=512, rank_algorithm="tile-rank-v2")
                manifest = dict(**identity, seed=row["sample_seed"], sample_count=512, target_tile_samples=512,
                                sample_plan=dict(**sampling, emitted_count=512),
                                artifacts=dict(tile_sample_path=paths["tile_sample_path"]))
                classes = [None] * 512
                if shape["k_sq"] == 32:
                    counts = dict(geo_I=1, geo_O=85, axis=85, diagonal=85, high_pressure=85, deterministic_random=171)
                    geo = dict(population=1, population_exhausted=defect != "exhaustion")
                    manifest.update(population_exhaustion=dict(geo_I=geo), class_counts=counts)
                    classes = [name for name, n in counts.items() for _ in range(n)]
                    if defect == "corner":
                        classes[0], classes[1] = classes[1], classes[0]
                paper.base.write(folder / "samples.manifest.json", manifest)
                (folder / "samples.tiles.jsonl").write_text("".join(
                    json.dumps(dict(**identity, sample_plan=sampling, sample_class=name, tile=dict(i=i, j=0))) + "\n"
                    for i, name in enumerate(classes)))
            elif label == "boundary":
                bz = paper.expected_bz(row)
                text = (f"BZ_I: candidate_count={bz['bz_i_candidate_count']} candidates={bz['bz_i_candidates']}\n"
                        f"BZ_O: candidate_count=1 candidates={bz['bz_o_candidates']}\n"
                        "PASS: no Gaussian-prime norms found in BZ_I union BZ_O")
            elif label == "tile-sample":
                text = "tile sample check PASS: checked=512 manifest=checked"
            elif label == "span-cert":
                text = "span certificate PASS: points=1"
                if defect == "proof":
                    text = "missing proof"
                if defect == "changed":
                    (folder / "span-cert.json").write_bytes(b"{}")
            elif label == "postflight":
                bundle = paper.pf.load_json(folder / "bundle.json")
                verdict = bundle["row"]["verdict"]
                positive = verdict == "SPANNING"
                self.assertEqual(bundle["row"]["claim_proof_required"], positive)
                self.assertEqual("span_certificate" in bundle, positive)
                for entry in bundle["artifacts"]:
                    self.assertEqual(entry["sha256"], paper.base.digest(Path(entry["path"])))
                grade = "SPAN_PROOF_PASS" if positive or defect == "grade" else "TILE_SAMPLE_AUDIT_PASS"
                paper.base.write(folder / "report.json",
                                 dict(errors=[], status=grade, detail=dict(sample_audit="PASS", verdict=verdict)))
            else:
                self.fail(label)
            (folder / f"{label}.stdout.log").write_text(text)
            return dict(returncode=0, timed_out=False, elapsed_seconds=2, peak_group_rss_bytes=100)

        with patch.object(experiment, "process", side_effect=process), patch.object(paper.time, "monotonic", return_value=200):
            experiment.queue()
        return calls

    def test_replay32_four_complete_audits(self):
        e = self.replay32()
        calls = self.simulate_probe(e, ["MOAT"] * 4)
        self.assertEqual(calls, ["campaign", "boundary", "tile-sample", "postflight"] * 4)
        for state in e.rows:
            self.assertEqual(state["canonical_grade"], "TILE_SAMPLE_AUDIT_PASS")
            self.assertEqual(state["manifested_regenerated_count"], 512)

    def test_replay32_stops_on_unexpected_crossing_or_bad_audit(self):
        base = self.root
        for defect in ("crossing", "grid", "timer", "exhaustion", "corner"):
            with self.subTest(defect=defect):
                self.args.out = self.root = base / defect
                e = self.replay32()
                with self.assertRaises(Error):
                    self.simulate_probe(e, ["SPANNING" if defect == "crossing" else "MOAT"], defect)
                self.assertEqual(e.rows[0]["execution_status"], "FAILED")
                self.assertIsNone(e.rows[0]["canonical_grade"])
                self.assertEqual(e.rows[1]["execution_status"], "BLOCKED_DEPENDENCY")

    def test_deferred_probe_requires_a_certified_replay(self):
        self.args.defer_trace = True
        with self.assertRaisesRegex(Error, "only for open probes"):
            paper.plan(self.args)
        e = self.probe("edge36-w32768", "edge36-w65536")
        for entry in self.plan["executions"]:
            self.assertEqual(entry["detector_command"], entry["command"][:-3] + [paper.EXACT])
        calls = self.simulate_probe(e, ["SPANNING", "SPANNING", "MOAT"])
        self.assertEqual(calls.count("campaign"), 3)
        self.assertEqual(calls.count("span-cert"), 1)
        self.assertEqual([r["canonical_grade"] for r in e.rows], ["SPAN_PROOF_PASS", "TILE_SAMPLE_AUDIT_PASS"])
        first = self.root / "rows" / e.rows[0]["id"] / "detector"
        self.assertEqual(e.rows[0]["detector"]["profile_sha256"], paper.base.digest(first / "profile.json"))
        self.assertNotIn("detector", e.rows[1])
        self.assertFalse((first / "span-cert.json").exists())
        row = self.plan["executions"][0]
        with self.assertRaisesRegex(Error, "cannot certify"):
            paper.validate_profile(paper.pf.load_json(first / "profile.json"), row, row["detector_command"],
                                   self.args, first.parent)

    def test_deferred_probe_refuses_inconsistency(self):
        self.args.defer_trace = True
        e = self.probe("cal36-w15787")
        with self.assertRaisesRegex(Error, "disagree"):
            self.simulate_probe(e, ["SPANNING", "MOAT"])
        self.assertIsNone(e.rows[0]["canonical_grade"])
        e = self.probe("cal36-w15788")
        self.plan["executions"][0]["detector_command"].insert(1, "--trace-spanning-path")
        with self.assertRaisesRegex(Error, "altered detector"):
            self.simulate_probe(e, ["MOAT"])
        self.assertIsNone(e.rows[0]["canonical_grade"])

    def test_probe_crossing_then_negative(self):
        e = self.probe("edge36-w65536", "edge36-w32768")
        calls = self.simulate_probe(e, ["SPANNING", "MOAT"])
        self.assertEqual(calls.count("span-cert"), 1)
        self.assertEqual([r["canonical_grade"] for r in e.rows], ["SPAN_PROOF_PASS", "TILE_SAMPLE_AUDIT_PASS"])
        self.assertEqual(e.rows[0]["certificate_points"], 1)
        self.assertEqual(e.rows[1]["certificate_status"], "NOT_APPLICABLE")
        self.assertTrue(all(r["expected_verdict"] is None for r in e.rows))
        self.assertTrue(all(r["expected"] is None for r in self.plan["executions"]))

    def test_probe_skip_doubling_after_negative(self):
        e = self.probe("edge36-w32768", "edge36-w65536")
        calls = self.simulate_probe(e, ["MOAT"])
        self.assertNotIn("span-cert", calls)
        self.assertEqual(calls.count("campaign"), 1)
        self.assertEqual(e.rows[1]["execution_status"], "SKIPPED_AFTER_MOAT")
        self.assertIsNone(e.rows[1]["canonical_grade"])

    def test_probe_unverified_observations_stay_ungraded(self):
        cases = [("SPANNING", "proof"), ("SPANNING", "changed"), ("SPANNING", "path"),
                 ("MOAT", "path"), ("MOAT", "grade"), ("UNKNOWN", None)]
        for width, (verdict, defect) in enumerate(cases, 15783):
            with self.subTest(verdict=verdict, defect=defect):
                e = self.probe(f"cal36-w{width}")
                with self.assertRaises(Error):
                    self.simulate_probe(e, [verdict], defect)
                self.assertIsNone(e.rows[0]["canonical_grade"])
                self.assertEqual(e.rows[0]["execution_status"], "FAILED")

    def test_probe_inconsistent_calibration(self):
        e = self.probe("cal36-w15783", "cal36-w15784")
        with self.assertRaisesRegex(Error, "narrower negative"):
            self.simulate_probe(e, ["MOAT", "SPANNING"])
        self.assertIsNone(e.rows[1]["canonical_grade"])


if __name__ == "__main__":
    unittest.main()
