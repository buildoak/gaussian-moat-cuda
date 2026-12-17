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

    def test_wrong_sample_or_stale_manifest(self):
        path = self.root / "samples.jsonl"
        identity = dict(**paper.geometry(self.row), region="full-octant", schema_version=2,
                        telemetry_level="audit", claim_id="k40-r855000001-w262144")
        seed = self.row["sample_seed"]
        plan = dict(seed=seed, target_count=512)
        manifest = dict(**identity, seed=seed, target_tile_samples=512, sample_count=512,
                        sample_plan=dict(**plan, emitted_count=512), artifacts=dict(tile_sample_path=str(path)))
        samples = [dict(**identity, sample_plan=plan, tile=dict(i=i, j=100)) for i in range(512)]
        def write(rows):
            path.write_text("".join(json.dumps(row) + "\n" for row in rows))
        write(samples)
        paper.validate_samples(self.row, manifest, path)
        with self.assertRaises(Error):
            paper.validate_samples(self.row, {**manifest, "seed": 1}, path)
        for bad in (samples[:-1], [samples[1]] + samples[1:],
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


if __name__ == "__main__":
    unittest.main()
