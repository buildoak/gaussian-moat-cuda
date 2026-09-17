#!/usr/bin/env python3
"""Deterministic preparation gates. No cloud or GPU execution."""
import copy
import io
import json
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import time
from types import SimpleNamespace
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

import broad_reentry as b

SHA = "a" * 40


class BroadTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.out = Path(self.temp.name) / "output"
        self.out.mkdir()
        self.m = b.load_manifest()
        self.rows = b.schedule(self.m)
        self.args = SimpleNamespace(out=self.out, source_sha=SHA)

    def profile(self, row):
        return {"radii": {"k_sq": row["k_sq"], "r_inner": row["r_inner"], "r_outer": row["r_outer"],
                           "width": row["r_outer"] - row["r_inner"]}, "region": "full-octant", "verdict": row["expected"],
                "build": {"commit": SHA, "cuda_arch": "sm_89", "identity": f"campaign_main_cuda:{SHA}:sm_89"},
                "command": b.command(self.out, row, self.m), "telemetry_level": "audit" if row["variant"] == "audit" else "profile",
                "stats_v2": {}, "early_exit_enabled": row["variant"] == "profile-ee", "early_exit_taken": False,
                "tiles": {"active": 100, "produced": 100, "ingested": 100}, "timings_seconds": {"total": 2},
                "chunk": {"target_tiles": 200000}, "host_tileop_counters": {"emitted_overflow_bit_count": 0},
                "overflow_counters": {k: 0 for k in ("k1_cand_overflow_count", "k4_prime_overflow_count", "k4_group_overflow_count", "k5_port_overflow_count")},
                "bz": {"checked": row["k_sq"] == 36, "clean": row["k_sq"] == 36, "override_used": row["k_sq"] != 36}}

    def test_exact_nineteen_rows_and_corrected_negative(self):
        self.assertEqual(len(self.rows), 19)
        self.assertEqual(sum(r["variant"] == "audit" for r in self.rows), 9)
        self.assertEqual(sum(r["required"] for r in self.rows), 11)
        negative = next(r for r in self.rows if r["id"] == "k36-lower-moat")
        self.assertEqual((negative["r_inner"], negative["r_outer"]), (72739560, 72772328))
        self.assertEqual([r["id"] for r in self.rows if r["variant"] == "audit" and r.get("certificate")], ["k36-span"])
        self.assertEqual([b.row_id(r) for r in self.rows[4:7]], ["k34-span/audit", "k34-span/profile-ee", "k34-span/profile-full"])

    def runpod_args(self):
        return SimpleNamespace(out=self.out, source_sha=SHA, bundle="runpod",
                               campaign_deadline_utc="2026-09-17T12:48:00Z",
                               seal_deadline_utc="2026-09-17T12:56:00Z")

    def runpod_experiment(self, minute=5):
        args = self.runpod_args()
        epoch = b.parse_utc("2026-09-17T12:00:00Z")
        with patch.object(b.time, "time", return_value=epoch + minute * 60), \
                patch.object(b.time, "monotonic", return_value=100):
            return b.Experiment(args, b.load_runpod_manifest())

    def test_runpod_frozen_selection_and_independent_copies(self):
        original = b.load_manifest()
        manifest = b.load_runpod_manifest()
        rows = b.schedule(manifest)
        self.assertEqual(len(rows), 16)
        self.assertEqual(sum(r["required"] for r in rows), 8)
        required = ["k36-span/audit", "k36-lower-moat/audit", "k34-span/audit",
                    "k34-span/profile-ee", "k34-span/profile-full", "k32-span/audit",
                    "k32-span/profile-full", "k32-span/profile-ee"]
        optional = ["k36-span/profile-full", "k36-span/profile-ee", "k26-span/audit",
                    "k26-span/profile-ee", "k26-span/profile-full", "k40-span/audit",
                    "k40-span/profile-ee", "k40-span/profile-full"]
        self.assertEqual([b.row_id(r) for r in rows if r["required"]], required)
        self.assertEqual([b.row_id(r) for r in rows], required + optional)
        original_by_id = {b.row_id(r): r for r in b.schedule(original)}
        for row in rows:
            self.assertEqual(row, {**original_by_id[b.row_id(row)], "required": b.row_id(row) in required})
        self.assertEqual(list(dict.fromkeys(r["k_sq"] for r in rows if r["required"])), [36, 34, 32])
        self.assertIn("boundary_semantics_assertion_contract", manifest["verification_test_regex"])
        rows[0]["r_inner"] = 1
        self.assertEqual(b.schedule(manifest)[0]["r_inner"], 80000000)
        self.assertEqual(original, b.load_manifest())
        changed = json.loads(b.RUNPOD_MANIFEST.read_text())
        changed["required"][0] = "k36-lower-moat/audit"
        target = self.out / "mutated.json"
        b.base.write(target, changed)
        with self.assertRaises(b.base.ReentryError):
            b.load_runpod_manifest(target)

    def test_runpod_plan_no_mutations_and_explicit_absolute_deadlines(self):
        target = self.out / "absent"
        args = self.runpod_args()
        with patch.object(subprocess, "Popen", side_effect=AssertionError("child launched")), redirect_stdout(io.StringIO()) as stream:
            self.assertEqual(b.main(["plan", "--bundle", "runpod", "--out", str(target), "--source-sha", SHA,
                                     "--campaign-deadline-utc", args.campaign_deadline_utc,
                                     "--seal-deadline-utc", args.seal_deadline_utc]), 0)
        planned = json.loads(stream.getvalue())
        self.assertEqual(planned["initial_build_ks"], [36, 34, 32])
        self.assertEqual(len(planned["executions"]), 16)
        self.assertFalse(target.exists())

    def test_explicit_repair_overrides_bounds_and_unchanged_science(self):
        args = self.runpod_args()
        manifest = b.load_runpod_manifest()
        self.assertEqual(b.operational_overrides(args), {})
        for field, maximum in (("repair_build_seconds", 300), ("lower_moat_timeout_seconds", 900),
                               ("optional_build_seconds", 300)):
            for value in (0, maximum + 1, True):
                setattr(args, field, value)
                with self.assertRaises(b.base.ReentryError):
                    b.operational_overrides(args)
            setattr(args, field, maximum)
        overrides = b.operational_overrides(args)
        repaired = b.apply_operational_overrides(manifest, overrides)
        original_rows, repaired_rows = b.schedule(manifest), b.schedule(repaired)
        lower = next(r for r in original_rows if b.row_id(r) == "k36-lower-moat/audit")
        repaired_lower = next(r for r in repaired_rows if b.row_id(r) == "k36-lower-moat/audit")
        self.assertEqual(b.row_id(repaired_rows[0]), "k36-span/audit")
        self.assertEqual(original_rows[0], repaired_rows[0])
        self.assertEqual(lower["audit_cap"], 420)
        self.assertEqual(repaired_lower["audit_cap"], 900)
        self.assertEqual(b.command(self.out, lower, manifest), b.command(self.out, repaired_lower, repaired))
        repaired_lower["audit_cap"] = 420
        self.assertEqual(original_rows, repaired_rows)
        epoch = b.parse_utc("2026-09-17T12:00:00Z")
        with patch.object(b.time, "time", return_value=epoch + 30 * 60), patch.object(b.time, "monotonic", return_value=100):
            e = b.Experiment(args, manifest)
        self.assertEqual(e.build_at, 400)
        self.assertEqual(e.kill_at, 100 + 18 * 60)
        self.assertEqual(e.seal_at, e.kill_at + 480)
        self.assertEqual(e.summary["operational_overrides"], overrides)
        self.assertEqual(e.deadlines["build_deadline_unix"], epoch + 1200)
        with patch.object(b.time, "time", return_value=epoch + 47 * 60), patch.object(b.time, "monotonic", return_value=100):
            late = b.Experiment(args, manifest)
        self.assertEqual(late.build_at, late.kill_at)
        args.bundle = "vast"
        with self.assertRaises(b.base.ReentryError):
            b.operational_overrides(args)

    def test_repair_plan_records_override_without_changing_deadlines(self):
        args = self.runpod_args()
        with redirect_stdout(io.StringIO()) as stream:
            b.main(["plan", "--bundle", "runpod", "--out", str(self.out / "absent"), "--source-sha", SHA,
                    "--campaign-deadline-utc", args.campaign_deadline_utc, "--seal-deadline-utc", args.seal_deadline_utc,
                    "--repair-build-seconds", "300", "--lower-moat-timeout-seconds", "900",
                    "--optional-build-seconds", "300"])
        plan = json.loads(stream.getvalue())
        self.assertEqual(plan["operational_overrides"], {"repair_build_seconds": 300, "lower_moat_timeout_seconds": 900,
                                                       "optional_build_seconds": 300})
        self.assertEqual(plan["manifest"]["operational_overrides"], plan["operational_overrides"])
        self.assertEqual(plan["deadlines"], b.deadline_identity(args))
        self.assertEqual(b.row_id(plan["executions"][0]), "k36-span/audit")
        self.assertEqual(plan["executions"][0]["audit_cap"], 600)
        lower = next(r for r in plan["executions"] if b.row_id(r) == "k36-lower-moat/audit")
        self.assertEqual(lower["audit_cap"], 900)

    def test_runpod_optional_rows_require_every_core_row_complete(self):
        required = [b.row_id(r) for r in b.schedule(b.load_runpod_manifest()) if r["required"]]
        for incomplete in required:
            with self.subTest(incomplete=incomplete):
                e = self.runpod_experiment()
                e.m["execution_order"] = [r for r in b.schedule(e.m) if not r["required"]]
                for state in e.rows:
                    if state["required"]:
                        state["execution_status"] = "FAILED" if state["id"] == incomplete else "COMPLETED"
                with patch.object(e, "build", side_effect=AssertionError("optional build before core")), \
                        patch.object(e, "run_row", side_effect=AssertionError("optional row before core")):
                    e.queue()
                self.assertTrue(all(s["execution_status"] == "BLOCKED_DEPENDENCY" for s in e.rows if not s["required"]))

    def test_runpod_retry_inherits_deadlines_and_expired_fails_before_child(self):
        first, retry = self.runpod_experiment(5), self.runpod_experiment(19)
        self.assertEqual(first.kill_at - first.started, 43 * 60)
        self.assertEqual(retry.kill_at - retry.started, 29 * 60)
        self.assertEqual(retry.build_at - retry.started, 60)
        self.assertEqual(retry.seal_at - retry.kill_at, 480)
        self.assertEqual(retry.kill_at - retry.child_deadline, 5)
        with patch.object(subprocess, "Popen", side_effect=AssertionError("child launched")):
            for minute in (48, 57, -1):
                with self.subTest(minute=minute), self.assertRaises(b.base.ReentryError):
                    self.runpod_experiment(minute)
        args = self.runpod_args()
        for value in ("2026-09-17T12:56:00", "2026-09-17T12:56:00+04:00", "bad"):
            with self.subTest(value=value), self.assertRaises(b.base.ReentryError):
                b.parse_utc(value)
        args.seal_deadline_utc = "2026-09-17T12:57:00Z"
        with self.assertRaises(b.base.ReentryError):
            b.deadline_identity(args)
        args.bundle = "vast"
        with self.assertRaises(b.base.ReentryError):
            b.deadline_identity(args)

    def test_runpod_pair_admission_reserves_both_checks_and_no_partial_start(self):
        e = self.runpod_experiment()
        pair = [r for r in b.schedule(e.m) if r["id"] == "k36-span" and r["variant"] != "audit"]
        e.m["execution_order"] = pair
        e.rows = [{"id": b.row_id(r), "required": False, "execution_status": "BLOCKED_DEPENDENCY"} for r in pair]
        e.summary["rows"] = e.rows
        e.built_ks.add(36)
        e.baselines["k36-span"] = 265.7
        campaigns, checks = b.pair_budget(pair[0], 265.7)
        self.assertEqual(checks, 240)
        with patch.object(b.time, "monotonic", return_value=e.child_deadline - campaigns - checks + 1), \
                patch.object(e, "run_row", side_effect=AssertionError("partial pair launched")):
            e.queue()
        self.assertTrue(all(r["execution_status"] == "SKIPPED_BUDGET" for r in e.rows))
        self.assertEqual(e.summary["pair_status"]["k36-span"], "PAIR_INCOMPLETE")

    def test_runpod_scientific_process_contains_termination_grace(self):
        e = self.runpod_experiment()
        with patch.object(b.base, "run_process", return_value={"returncode": 0, "elapsed_seconds": 0}) as runner:
            e.process(["not-launched"], self.out, "fixture", 10000)
        self.assertEqual(runner.call_args.args[4], e.kill_at - 5)

    def test_runpod_second_pair_member_rechecks_its_checker_reserve(self):
        e = self.runpod_experiment()
        row = next(r for r in b.schedule(e.m) if r["id"] == "k36-span" and r["variant"] == "profile-ee")
        with patch.object(b.time, "monotonic", return_value=e.child_deadline - 120), \
                patch.object(e, "process", side_effect=AssertionError("campaign started without check reserve")):
            self.assertFalse(e.run_row(row, 100))
        self.assertEqual(e.summary["pair_status"]["k36-span"], "PAIR_INCOMPLETE")

    def test_runpod_exact_gpu_identity(self):
        self.assertEqual(b.validate_gpu_identity("NVIDIA GeForce RTX 4090, GPU-abc, 24564\n")["uuid"], "GPU-abc")
        for output in ("NVIDIA RTX 3090, GPU-abc, 24564", "NVIDIA GeForce RTX 4090, GPU-abc, 12000",
                       "NVIDIA GeForce RTX 4090, , 24564", "NVIDIA GeForce RTX 4090, GPU-a, 24564\nNVIDIA GeForce RTX 4090, GPU-b, 24564"):
            with self.subTest(output=output), self.assertRaises(b.base.ReentryError):
                b.validate_gpu_identity(output)

    def test_explicit_gpu_models_architectures_and_profile_identity(self):
        expected = {
            "89": ["NVIDIA GeForce RTX 4090", "NVIDIA L40", "NVIDIA L40S", "NVIDIA RTX 6000 Ada Generation"],
            "86": ["NVIDIA GeForce RTX 3090", "NVIDIA GeForce RTX 3090 Ti", "NVIDIA A40", "NVIDIA RTX A6000"],
            "80": ["NVIDIA A100 80GB PCIe", "NVIDIA A100-SXM4-40GB", "NVIDIA A100-SXM4-80GB"],
            "90": ["NVIDIA H100 NVL", "NVIDIA H100 PCIe", "NVIDIA H100 80GB HBM3"],
        }
        self.assertEqual(set(b.GPU_ARCHITECTURES), {gpu for models in expected.values() for gpu in models})
        row = self.rows[0]
        for arch, models in expected.items():
            for gpu in models:
                with self.subTest(gpu=gpu):
                    identity = b.validate_gpu_identity(f"{gpu}, GPU-abc, 24564", gpu)
                    self.assertEqual(identity["cuda_arch"], f"sm_{arch}")
                    wrong_gpu = "NVIDIA A40" if gpu != "NVIDIA A40" else b.DEFAULT_GPU
                    with self.assertRaises(b.base.ReentryError):
                        b.validate_gpu_identity(f"{wrong_gpu}, GPU-abc, 24564", gpu)
                    for bad in (f"{gpu}, GPU-abc, 22999", f"{gpu}, , 24564",
                                f"{gpu}, GPU-abc, 24564\n{gpu}, GPU-def, 24564"):
                        with self.assertRaises(b.base.ReentryError):
                            b.validate_gpu_identity(bad, gpu)
                    profile = self.profile(row)
                    profile["build"].update(cuda_arch=f"sm_{arch}", identity=f"campaign_main_cuda:{SHA}:sm_{arch}")
                    b.validate_profile(profile, row, b.command(self.out, row, self.m), SHA, self.m, gpu)
                    for field in ("cuda_arch", "identity"):
                        wrong = copy.deepcopy(profile)
                        wrong_arch = "sm_89" if arch == "90" else "sm_90"
                        wrong["build"][field] = wrong_arch if field == "cuda_arch" else f"campaign_main_cuda:{SHA}:{wrong_arch}"
                        with self.assertRaises(b.base.ReentryError):
                            b.validate_profile(wrong, row, b.command(self.out, row, self.m), SHA, self.m, gpu)
        for unsupported in ("NVIDIA GeForce RTX 5090", "NVIDIA RTX PRO 6000 Blackwell Server Edition", "NVIDIA H100"):
            with self.assertRaises(b.base.ReentryError):
                b.validate_gpu_identity(f"{unsupported}, GPU-abc, 96000", unsupported)

    def test_explicit_gpu_plan_and_build_architecture(self):
        for gpu, arch in ((b.DEFAULT_GPU, "89"), ("NVIDIA A40", "86"), ("NVIDIA A100 80GB PCIe", "80"),
                          ("NVIDIA H100 NVL", "90"), ("NVIDIA H100 PCIe", "90"), ("NVIDIA H100 80GB HBM3", "90")):
            with self.subTest(gpu=gpu), redirect_stdout(io.StringIO()) as stream:
                b.main(["plan", "--out", str(self.out / "absent"), "--source-sha", SHA, "--expected-gpu", gpu])
                planned = json.loads(stream.getvalue())
                self.assertEqual((planned["expected_gpu"], planned["cuda_arch"]), (gpu, f"sm_{arch}"))
                self.assertEqual(planned["manifest"]["cuda_arch"], arch)
                args = SimpleNamespace(out=self.out / gpu, source_sha=SHA, expected_gpu=gpu)
                args.out.mkdir()
                e = b.Experiment(args, self.m)
                self.assertEqual(e.m["cuda_arch"], arch)
                self.assertEqual(self.m["cuda_arch"], "89")  # Generic bundle stays a template.
                e.m = copy.deepcopy(e.m)
                e.m["cuda_tests"] = []
                configured = []
                def process(cmd, logs, label, *args, **kwargs):
                    logs.mkdir(exist_ok=True)
                    if label == "configure-k36":
                        configured.append(cmd)
                        Path(cmd[cmd.index("-B") + 1]).mkdir()
                    if label == "test-list-k36":
                        b.base.write(logs / f"{label}.stdout.log", {"tests": []})
                    return {"returncode": 0}
                with patch.object(e, "process", side_effect=process), patch.object(b.base, "digest", return_value="fixture"):
                    e.build([36], include_verification=False)
                self.assertEqual([flag for flag in configured[0] if flag.startswith("-DCMAKE_CUDA_ARCHITECTURES=")],
                                 [f"-DCMAKE_CUDA_ARCHITECTURES={arch}"])
                row = self.rows[0]
                with patch.object(b, "validate_profile", side_effect=b.base.ReentryError("probe")) as check:
                    with self.assertRaisesRegex(b.base.ReentryError, "probe"):
                        e.checks(row, self.out, [], {}, {})
                self.assertEqual(check.call_args.args[-1], gpu)

    def test_runpod_serialized_manifest_matches_selected_gpu_before_host_checks(self):
        template = b.load_runpod_manifest()
        for gpu, arch in ((b.DEFAULT_GPU, "89"), ("NVIDIA A100-SXM4-80GB", "80"), ("NVIDIA H100 NVL", "90")):
            with self.subTest(gpu=gpu):
                target = self.out / arch
                args = self.runpod_args()
                flags = ["--bundle", "runpod", "--out", str(target), "--source-sha", SHA,
                         "--campaign-deadline-utc", args.campaign_deadline_utc,
                         "--seal-deadline-utc", args.seal_deadline_utc]
                if gpu != b.DEFAULT_GPU:
                    flags += ["--expected-gpu", gpu]
                with redirect_stdout(io.StringIO()) as stream:
                    self.assertEqual(b.main(["plan", *flags]), 0)
                planned = json.loads(stream.getvalue())
                expected = {**template, "cuda_arch": arch}
                self.assertEqual(planned["manifest"], expected)
                # Deliberately fail the first host gate: no GPU/build/remote work.
                with patch.object(b.platform, "system", return_value="Linux"), \
                        patch.object(b.time, "time", return_value=b.parse_utc("2026-09-17T12:05:00Z")), \
                        patch.object(b.base, "verify_source", return_value={}), \
                        patch.object(b.base, "effective_memory", return_value={"effective_available_bytes": 0}), \
                        patch.object(b.Experiment, "build", side_effect=AssertionError("host gate bypassed")), \
                        patch.object(b.base, "collect", return_value="fixture"), redirect_stdout(io.StringIO()):
                    self.assertEqual(b.main(["execute", *flags]), 1)
                self.assertEqual(b.pf.load_json(target / "planned-manifest.json"), expected)
                result = b.pf.load_json(target / "result.json")
                self.assertEqual(result["cuda_arch"], f"sm_{arch}")
                self.assertIn("effective memory below 48GiB", result["error"])
        self.assertEqual(b.load_runpod_manifest(), template)

    def test_wrong_actual_gpu_fails_before_build(self):
        target = self.out / "execute"
        def process(cmd, logs, label, *args, **kwargs):
            logs.mkdir(exist_ok=True)
            output = {"gpu-processes": "", "gpu-memory": "49140\n",
                      "gpu-identity": "NVIDIA A40, GPU-abc, 49140\n"}.get(label, "fixture")
            (logs / f"{label}.stdout.log").write_text(output)
            return {"returncode": 0}
        with patch.object(b.platform, "system", return_value="Linux"), \
                patch.object(b.os, "sched_getaffinity", return_value={0}, create=True), \
                patch.object(b.base, "verify_source", return_value={}), \
                patch.object(b.base, "effective_memory", return_value={"effective_available_bytes": 48 * 2**30}), \
                patch.object(b.shutil, "disk_usage", return_value=SimpleNamespace(free=16 * 2**30)), \
                patch.object(b.Experiment, "process", side_effect=process), \
                patch.object(b.Experiment, "build", side_effect=AssertionError("built mismatched GPU")) as build, \
                patch.object(b.base, "collect", return_value="fixture"), redirect_stdout(io.StringIO()):
            self.assertEqual(b.main(["execute", "--out", str(target), "--source-sha", SHA,
                                     "--expected-gpu", "NVIDIA L40S"]), 1)
        build.assert_not_called()
        self.assertIn("exact NVIDIA L40S", b.pf.load_json(target / "result.json")["error"])

    def test_nested_cgroup_observer_paths_include_all_ancestors(self):
        root = self.out / "cgroup"
        membership = self.out / "membership"
        membership.write_text("0::/nested/container\n")
        paths = b.cgroup_memory_paths(root, membership)
        self.assertIn(root / "nested/container", paths)
        self.assertIn(root / "nested", paths)
        self.assertIn(root, paths)
        membership.write_text("0::/../../outside\n")
        self.assertTrue(all(p.is_relative_to(root) for p in b.cgroup_memory_paths(root, membership)))

    def test_runpod_builds_only_required_ks_and_assertion_contract(self):
        e = self.runpod_experiment()
        e.m["cuda_tests"] = []
        configured, verification_tests = [], []
        def fake_process(cmd, logs, label, *args, **kwargs):
            logs.mkdir(exist_ok=True)
            if "-B" in cmd:
                Path(cmd[cmd.index("-B") + 1]).mkdir(parents=True)
                configured.append(label)
            if label.startswith("test-list-"):
                b.base.write(logs / f"{label}.stdout.log", {"tests": []})
            if label == "verification-tests":
                verification_tests.append(cmd)
            return {"returncode": 0}
        with patch.object(e, "process", side_effect=fake_process), \
                patch.object(b.base, "digest", return_value="fixture-only"), \
                patch.object(b, "verify_json_source", return_value={"fixture_only": True}):
            e.build()
        self.assertEqual(configured, ["configure-verification", "configure-k36", "configure-k34", "configure-k32"])
        self.assertEqual(e.built_ks, {36, 34, 32})
        self.assertIn("boundary_semantics_assertion_contract", verification_tests[0][-1])

    def test_optional_build_requires_build_campaign_and_checker_budget(self):
        for allowance in (180, 300):
            with self.subTest(allowance=allowance):
                e = self.runpod_experiment()
                self.assertEqual(e.optional_build_seconds, 180)
                e.optional_build_seconds = allowance
                row = next(r for r in b.schedule(e.m) if r["id"] == "k26-span" and r["variant"] == "audit")
                e.m["execution_order"] = [row]
                for state in e.rows:
                    if state["required"]:
                        state["execution_status"] = "COMPLETED"
                needed = allowance + row["audit_cap"] + e.m["check_seconds"]
                with patch.object(b.time, "monotonic", return_value=e.child_deadline - needed + 1), \
                        patch.object(e, "build", side_effect=AssertionError("optional build admitted without reserve")):
                    e.queue()
                self.assertEqual(next(s for s in e.rows if s["id"] == b.row_id(row))["execution_status"], "SKIPPED_BUDGET")

    def test_optional_build_reservation_stage_deadline_and_postbuild_recheck(self):
        for explicit in (False, True):
            for overrun in (False, True):
                with self.subTest(explicit=explicit, overrun=overrun):
                    args = self.runpod_args()
                    args.out = self.out / f"optional-{explicit}-{overrun}"
                    args.out.mkdir()
                    if explicit:
                        args.optional_build_seconds = 300
                    with patch.object(b.time, "time", return_value=b.parse_utc("2026-09-17T12:05:00Z")):
                        e = b.Experiment(args, b.load_runpod_manifest())
                    allowance = 300 if explicit else 180
                    self.assertEqual(e.optional_build_seconds, allowance)
                    if explicit:
                        self.assertEqual(e.m["operational_overrides"]["optional_build_seconds"], allowance)
                        self.assertEqual(e.summary["operational_overrides"]["optional_build_seconds"], allowance)
                    row = next(r for r in b.schedule(e.m) if b.row_id(r) == "k26-span/audit")
                    e.m["execution_order"] = [row]
                    e.m["cuda_tests"] = ["test_geo_i128_sweep"]
                    for state in e.rows:
                        if state["required"]:
                            state["execution_status"] = "COMPLETED"
                    needed = row["audit_cap"] + e.m["check_seconds"]
                    start = e.child_deadline - allowance - needed
                    clock = [start]
                    stages = []
                    def process(cmd, logs, label, seconds, deadline, **kwargs):
                        logs.mkdir(exist_ok=True)
                        stages.append((label, seconds, deadline))
                        if label == "configure-k26":
                            Path(cmd[cmd.index("-B") + 1]).mkdir()
                        if label == "test-list-k26":
                            b.base.write(logs / f"{label}.stdout.log", {"tests": [
                                {"name": "test_geo_i128_sweep", "command": ["fixture"]}]})
                        if label == "k26-test_geo_i128_sweep":
                            (logs / f"{label}.stdout.log").write_text("fixture")
                            (logs / f"{label}.stderr.log").write_text("")
                        if label == "diagnostic-smoke-k26":
                            clock[0] = start + allowance + (1 if overrun else 0)
                        return {"returncode": 0}
                    with patch.object(b.time, "monotonic", side_effect=lambda: clock[0]), \
                            patch.object(e, "process", side_effect=process), \
                            patch.object(b.base, "digest", return_value="fixture"), \
                            patch.object(e, "run_row", return_value=True) as run_row:
                        e.queue()
                    self.assertTrue(stages)
                    self.assertTrue(all(deadline == start + allowance for _, _, deadline in stages))
                    self.assertIn(("k26-test_geo_i128_sweep", 90, start + allowance), stages)
                    self.assertLessEqual(start + allowance, e.child_deadline)
                    self.assertEqual(run_row.call_count, 0 if overrun else 1)
                    events = [json.loads(line) for line in (args.out / "events.jsonl").read_text().splitlines()]
                    admitted = next(event for event in events if event["event"] == "optional-build-admitted")
                    self.assertEqual(admitted["reserved_seconds"], allowance + needed)
                    if overrun:
                        self.assertEqual(next(s for s in e.rows if s["id"] == b.row_id(row))["execution_status"], "SKIPPED_BUDGET")

    def test_safe_recovery_drill_records_real_timeout_cleanup_and_fresh_success(self):
        # Real disposable local Python children, no CUDA/cloud/build commands.
        e = b.Experiment(self.args, self.m)
        e.recovery_drill()
        result = b.pf.load_json(self.out / "recovery-drill/result.json")
        self.assertEqual(result["status"], "PASS")
        self.assertTrue(b.pf.load_json(self.out / "recovery-drill/timeout.process.json")["timed_out"])
        self.assertEqual(b.pf.load_json(self.out / "recovery-drill/success.process.json")["returncode"], 0)
        with self.assertRaises(ProcessLookupError):
            b.os.killpg(result["process_group_gone"], 0)

    def test_plan_has_no_child_or_output_mutation(self):
        target = self.out / "absent"
        with patch.object(subprocess, "Popen", side_effect=AssertionError("child launched")), redirect_stdout(io.StringIO()) as stream:
            self.assertEqual(b.main(["plan", "--out", str(target), "--source-sha", SHA,
                                     "--json-source", str(target / "absent-cache")]), 0)
        self.assertFalse(target.exists())
        planned = json.loads(stream.getvalue())
        self.assertEqual(len(planned["executions"]), 19)
        self.assertEqual((planned["expected_gpu"], planned["cuda_arch"]), (b.DEFAULT_GPU, "sm_89"))

    def test_commands_audit_vs_profile_pairs_and_nonsquare_override(self):
        for row in self.rows:
            cmd = b.command(self.out, row, self.m)
            self.assertEqual("--allow-uncertified-boundary-band" in cmd, row["k_sq"] != 36)
            self.assertEqual("--no-early-exit" in cmd, row["variant"] != "profile-ee")
            self.assertEqual("--tile-sample-count" in cmd, row["variant"] == "audit")
            self.assertEqual("--emit-span-cert" in cmd, row["variant"] == "audit" and bool(row.get("certificate")))
            b.validate_profile(self.profile(row), row, cmd, SHA, self.m)

    def test_deadline_admission_reserves_checks(self):
        self.assertTrue(b.admit(2900, 300, self.m))
        self.assertFalse(b.admit(3000, 1, self.m))
        self.assertFalse(b.admit(2900, 401, self.m))
        self.assertEqual(b.pair_budget(self.rows[0], 3.5), (67, 240))

    def test_second_pair_member_cannot_start_after_minute50(self):
        e = b.Experiment(self.args, self.m)
        row = next(r for r in self.rows if r["id"] == "k34-span" and r["variant"] == "profile-full")
        with patch.object(b.time, "monotonic", return_value=e.started + 3000), patch.object(e, "process", side_effect=AssertionError("GPU start")):
            self.assertFalse(e.run_row(row, 120))
        self.assertFalse((self.out / "rows" / b.row_id(row)).exists())
        self.assertEqual(next(r for r in e.rows if r["id"] == b.row_id(row))["execution_status"], "SKIPPED_BUDGET")

    def test_profile_provenance_overflow_and_verdict_fail_closed(self):
        row = self.rows[0]
        for key, value in (("verdict", "MOAT"), ("command", ["other"]), ("early_exit_enabled", True), ("stats_v2", None)):
            p = self.profile(row)
            p[key] = value
            with self.subTest(key=key), self.assertRaises(b.base.ReentryError):
                b.validate_profile(p, row, b.command(self.out, row, self.m), SHA, self.m)
        p = self.profile(row)
        p["bz"]["override_used"] = False
        with self.assertRaises(b.base.ReentryError):
            b.validate_profile(p, row, b.command(self.out, row, self.m), SHA, self.m)

    def test_nonsquare_canonical_pass_is_rejected_not_laundered(self):
        row = self.rows[0]
        expected = {"status": "REJECT", "errors": sorted(b.BZ_ERRORS)}
        self.assertEqual(b.canonical_check(row, expected, {"returncode": 1}, True), "REJECT")
        for report, rc in (({"status": "TILE_SAMPLE_AUDIT_PASS", "errors": []}, 0),
                           ({"status": "REJECT", "errors": sorted(b.BZ_ERRORS | {"tile mismatch"})}, 1),
                           (expected, 2)):
            with self.assertRaises(b.base.ReentryError):
                b.canonical_check(row, report, {"returncode": rc}, True)

    def test_k36_requires_requested_grade_and_sample(self):
        row = next(r for r in self.rows if r["id"] == "k36-span" and r["variant"] == "audit")
        report = {"status": "SPAN_PROOF_PASS", "errors": [], "detail": {"sample_audit": "PASS", "verdict": "SPANNING"}}
        self.assertEqual(b.canonical_check(row, report, {"returncode": 0}, True), "SPAN_PROOF_PASS")
        with self.assertRaises(b.base.ReentryError):
            b.canonical_check(row, report, {"returncode": 0}, False)

    def test_sample_free_profiles_preserve_exact_reject_for_k36_and_nonsquare(self):
        for row in (r for r in self.rows if r["variant"] != "audit"):
            p = self.profile(row)
            p["stats_v2"] = dict(tile_samples_written=0, sample_manifest_path="", tile_sample_path="", span_cert_path="")
            errors = b.PROFILE_PATH_ERRORS | (b.BZ_ERRORS if row["k_sq"] != 36 else set())
            report = {"status": "REJECT", "errors": sorted(errors)}
            with self.subTest(row=b.row_id(row)):
                self.assertEqual(b.canonical_check(row, report, {"returncode": 1}, False, profile=p), "REJECT")
                for extra in ("tile mismatch", "overflow", "sample_audit.status must be PASS"):
                    with self.assertRaises(b.base.ReentryError):
                        b.canonical_check(row, {**report, "errors": sorted(errors | {extra})}, {"returncode": 1}, False, profile=p)
                for key, value in (("tile_samples_written", 1), ("sample_manifest_path", "evidence.json"), ("span_cert_path", None)):
                    bad = copy.deepcopy(p)
                    bad["stats_v2"][key] = value
                    with self.assertRaises(b.base.ReentryError):
                        b.canonical_check(row, report, {"returncode": 1}, False, profile=bad)
                for flag in ("--tile-sample-count", "--emit-span-cert=proof.json", "--sample-manifest"):
                    bad = copy.deepcopy(p)
                    bad["command"].append(flag)
                    with self.assertRaises(b.base.ReentryError):
                        b.canonical_check(row, report, {"returncode": 1}, False, profile=bad)
                for process in ({"returncode": 0}, {"returncode": 1, "timed_out": True}):
                    with self.assertRaises(b.base.ReentryError):
                        b.canonical_check(row, report, process, False, profile=p)
                audit = {**row, "variant": "audit"}
                with self.assertRaises(b.base.ReentryError):
                    b.canonical_check(audit, report, {"returncode": 1}, False, profile=p)

    def test_testfailure_allowlist_requires_name_code_and_exact_signature(self):
        msg = "ERROR: boundary band is not BZ-clean or exact BZ check is unsupported for K=26. Use --allow-uncertified-boundary-band only for non-accepted diagnostics."
        self.assertTrue(b.known_test_failure(26, "campaign_main_cuda_small_octant", {"returncode": 3}, msg, "", self.m))
        for k, name, rc, stderr in ((36, "campaign_main_cuda_small_octant", 3, msg), (26, "test_full_tileop_parity", 3, msg),
                                    (26, "campaign_main_cuda_small_octant", 1, msg), (26, "campaign_main_cuda_small_octant", 3, msg + " corruption")):
            self.assertFalse(b.known_test_failure(k, name, {"returncode": rc}, stderr, "", self.m))

    def test_execution_success_preserves_four_incomplete_gpu_scopes(self):
        fixtures = [
            ("test_full_tileop_parity", "pending GPU: full 256 B parity compared CPU oracle only", "CPU_ONLY", "stdout"),
            ("test_face_groups_parity", "pending GPU: K5 face group parity compared CPU oracle only", "PARTIAL_GPU", "stdout"),
            ("test_k3k4_parent_parity", "test_k3k4_parent_parity: pending GPU K3/K4 test API. Expected symbols:", "CPU_ONLY", "stderr"),
            ("test_dense_remap_adversarial", "test_dense_remap_adversarial: pending GPU K3/K4 test API. Expected symbols:", "CPU_ONLY", "stderr"),
        ]
        for name, marker, scope, channel in fixtures:
            with self.subTest(name=name):
                output = {"stdout": "", "stderr": ""}
                output[channel] = marker + "\n"
                outcome = b.test_outcome(name, {"returncode": 0}, self.out, False, **output)
                self.assertEqual(outcome["execution_status"], "COMPLETED")
                self.assertEqual(outcome["coverage_status"], "INCOMPLETE_GPU_PARITY")
                self.assertEqual(outcome["gpu_scope"], scope)
                self.assertEqual(outcome["pending_gpu_messages"], [marker])
                # Removing a warning is not evidence that the GPU API was wired.
                silent = b.test_outcome(name, {"returncode": 0}, self.out, False, "", "")
                self.assertEqual(silent["coverage_status"], "UNASSESSED")
                self.assertEqual(silent["gpu_scope"], "UNASSESSED")

    def test_unknown_pending_or_success_output_never_claims_gpu_coverage(self):
        for name in ("unknown_test", "test_face_groups_parity"):
            for output in ("PASS: full GPU parity!\n", "new test: PENDING GPU implementation\n"):
                outcome = b.test_outcome(name, {"returncode": 0}, self.out, False, output, "")
                self.assertEqual(outcome["gpu_scope"], "UNASSESSED")
                self.assertEqual(outcome["coverage_status"],
                                 "INCOMPLETE_GPU_PARITY" if "PENDING" in output else "UNASSESSED")

    def test_coverage_metadata_does_not_promote_expected_reject_or_failure(self):
        for process, known, expected in (({"returncode": 3}, True, "EXPECTED_REJECTION"),
                                         ({"returncode": 1}, False, "FAILED"),
                                         ({"returncode": 0, "timed_out": True}, False, "FAILED")):
            outcome = b.test_outcome("test_full_tileop_parity", process, self.out, known,
                                     "pending GPU: full 256 B parity compared CPU oracle only\n", "")
            self.assertEqual(outcome["execution_status"], expected)
            self.assertEqual(outcome["returncode"], process["returncode"])
            self.assertEqual(outcome["known_nonsquare_BZ_failure"], known)
            self.assertEqual(outcome["gpu_scope"], "UNASSESSED")

    def test_build_persists_partial_coverage_in_each_test_ledger_with_fake_processes(self):
        # Harness integration only: no compiler, GPU command, or test binary runs.
        self.m["cuda_tests"] = ["test_face_groups_parity"]
        experiment = b.Experiment(self.args, self.m)
        marker = "pending GPU: K5 face group parity compared CPU oracle only\n"
        def fake_process(cmd, logs, label, *args, **kwargs):
            logs.mkdir(exist_ok=True)
            if "-B" in cmd:
                Path(cmd[cmd.index("-B") + 1]).mkdir(parents=True)
            if label.startswith("test-list-"):
                b.base.write(logs / f"{label}.stdout.log", {"tests": [
                    {"name": "test_face_groups_parity", "command": ["not-executed"]}]})
            elif label.endswith("-test_face_groups_parity"):
                (logs / f"{label}.stdout.log").write_text(marker)
                (logs / f"{label}.stderr.log").write_text("")
            return {"returncode": 0}
        with patch.object(experiment, "process", side_effect=fake_process), \
                patch.object(b.base, "digest", return_value="fixture-only"), \
                patch.object(b, "verify_json_source", return_value={"fixture_only": True}):
            experiment.build()
        for k in (26, 32, 34, 36, 40):
            [outcome] = json.loads((self.out / f"tests-k{k}.json").read_text())
            self.assertEqual(outcome["execution_status"], "COMPLETED")
            self.assertEqual(outcome["coverage_status"], "INCOMPLETE_GPU_PARITY")
            self.assertEqual(outcome["gpu_scope"], "PARTIAL_GPU")

    def test_known_quota_exception_cannot_cover_other_rows_or_errors(self):
        msg = self.m["known_k26_quota_stderr"]
        self.assertTrue(b.quota_exception(self.rows[0], {"returncode": 1}, msg, "", self.m))
        self.assertFalse(b.quota_exception(self.rows[1], {"returncode": 1}, msg, "", self.m))
        self.assertFalse(b.quota_exception(self.rows[0], {"returncode": 1}, msg + "\nERROR: mismatch", "", self.m))

    def test_pairs_compare_geometry_binary_and_actual_early_exit(self):
        pair = [r for r in self.rows if r["id"] == "k34-span" and r["variant"] != "audit"]
        early, full = map(self.profile, pair)
        early["early_exit_taken"] = True
        early["tiles"].update(ingested=5, produced=7)
        self.assertEqual(b.pair_compare(early, full)["early_produced_not_ingested"], 2)
        full["command"].append("--trace-spanning-path")
        with self.assertRaises(b.base.ReentryError):
            b.pair_compare(early, full)

    def test_campaign_failure_retains_row_logs_result_and_configuration_bundle(self):
        e = b.Experiment(self.args, self.m)
        def fail(cmd, logs, label, seconds, *a, **kw):
            return b.base.run_process([sys.executable, "-c", "import sys; print('evidence'); sys.exit(7)"],
                                     logs, label, 5, time.monotonic() + 5, timed=False)
        with patch.object(e, "process", side_effect=fail), self.assertRaises(b.base.ReentryError):
            e.run_row(self.rows[0], 60)
        self.assertEqual(e.rows[0]["execution_status"], "FAILED")
        build = self.out / "build-k26"
        build.mkdir()
        (build / "CMakeCache.txt").write_text("failing-config")
        e.copy_build_evidence(build, "k26")
        with tarfile.open(b.base.collect(self.out)) as archive:
            names = archive.getnames()
            self.assertIn("output/configuration-evidence/k26/CMakeCache.txt", names)
            self.assertIn("output/rows/k26-span/audit/campaign.process.json", names)
            self.assertIn("output/rows/k26-span/audit/row.json", names)

    def test_actual_k26_failed_manifest_bundle_retains_exact_reject(self):
        historical = b.ROOT / "results/k26-k36-telemetry-calibration-20260508"
        checker = b.ROOT / "verification/build/postflight_check"
        profile_path = historical / "profiles/k26_k26_endpoint_last_span_.profile.json"
        if not profile_path.exists() or not checker.exists():
            self.skipTest("local historical/C++ integration inputs unavailable")
        profile = b.pf.load_json(profile_path)
        row = b.pf.build_row(profile, profile_path, "audit", "audit", False)
        bundle = b.pf.build_bundle(profile_path, profile, row, None,
                                  historical / "samples/k26_k26_endpoint_last_span_.sample-manifest.json",
                                  historical / "samples/k26_k26_endpoint_last_span_.samples.jsonl", None, None, {"returncode": 1})
        b.base.write(self.out / "bundle.json", bundle)
        result = subprocess.run([str(checker), str(self.out / "bundle.json"), "--report", str(self.out / "report.json")], capture_output=True, text=True)
        report = b.pf.load_json(self.out / "report.json")
        self.assertEqual(set(report["errors"]), b.BZ_ERRORS | b.QUOTA_ERRORS)
        self.assertEqual(b.canonical_check(self.rows[0], report, {"returncode": result.returncode}, False, True), "REJECT")

    def test_ctest_cwd_real_sibling_command_and_recorded_directory(self):
        build = self.out / "build-k26"
        build.mkdir()
        sibling = build / "sibling"
        sibling.write_text("#!/bin/sh\nprintf 'sibling-found\\n'\n")
        sibling.chmod(0o755)
        test = {"properties": [{"name": "WORKING_DIRECTORY", "value": str(build)}]}
        cwd = b.ctest_working_directory(test, build)
        e = b.Experiment(self.args, self.m)
        actual_run = b.base.run_process
        def run_without_gnu_time(*args, **kwargs):
            return actual_run(*args, **kwargs, timed=False)
        driver = [sys.executable, "-c", "import subprocess; subprocess.run(['./sibling'], check=True)"]
        with patch.object(b.base, "run_process", side_effect=run_without_gnu_time):
            e.process(driver, self.out / "logs", "cwd-regression", 5, cwd=cwd)
        self.assertEqual((self.out / "logs/cwd-regression.stdout.log").read_text(), "sibling-found\n")
        self.assertEqual(b.pf.load_json(self.out / "logs/cwd-regression.process.json")["cwd"], str(build.resolve()))
        # The same real program reproduces the original failure outside the build.
        with self.assertRaises(b.base.ReentryError):
            actual_run(driver, self.out / "logs", "wrong-cwd", 5, time.monotonic() + 5, timed=False, cwd=self.out)

    def test_ctest_default_and_invalid_working_directories(self):
        build = self.out / "build-k26"
        build.mkdir()
        self.assertEqual(b.ctest_working_directory({}, build), build.resolve())
        self.assertEqual(b.ctest_working_directory({"properties": [{"name": "WORKING_DIRECTORY", "value": "."}]}, build), build.resolve())
        (build / "outside-link").symlink_to(self.out, target_is_directory=True)
        for value in (None, "", str(self.out), "../", "missing", "outside-link"):
            with self.subTest(value=value), self.assertRaises((b.base.ReentryError, OSError)):
                b.ctest_working_directory({"properties": [{"name": "WORKING_DIRECTORY", "value": value}]}, build)
        with self.assertRaises(OSError):
            b.ctest_working_directory({}, self.out / "missing-build")
        with self.assertRaises(b.base.ReentryError):
            b.ctest_working_directory({"properties": [{"name": "WORKING_DIRECTORY", "value": "."}] * 2}, build)

    def test_missing_process_cwd_is_recorded_without_launch(self):
        with patch.object(subprocess, "Popen", side_effect=AssertionError("must not launch")), self.assertRaises(OSError):
            b.base.run_process([sys.executable], self.out / "logs", "missing-cwd", 5,
                               time.monotonic() + 5, timed=False, cwd=self.out / "absent")
        record = b.pf.load_json(self.out / "logs/missing-cwd.process.json")
        self.assertIsNone(record["returncode"])
        self.assertEqual(record["cwd"], str(self.out / "absent"))

    def test_json_cache_rejects_wrong_dirty_ignored_and_hidden_changes(self):
        cache = self.out / "cache"
        cache.mkdir()
        def git(*args):
            return subprocess.check_output(["git", "-C", str(cache), *args], text=True, stderr=subprocess.DEVNULL).strip()
        git("init")
        (cache / "include/nlohmann").mkdir(parents=True)
        (cache / "include/nlohmann/json.hpp").write_text("fixture header")
        (cache / "CMakeLists.txt").write_text("fixture cmake")
        (cache / ".gitignore").write_text("ignored\n")
        git("add", ".")
        git("-c", "user.name=Test", "-c", "user.email=test@example.invalid", "commit", "-m", "fixture")
        with self.assertRaises(b.base.ReentryError):
            b.verify_json_source(cache)  # Correct structure, wrong pinned commit.
        with patch.object(b, "JSON_SOURCE_SHA", git("rev-parse", "HEAD")):
            identity = b.verify_json_source(cache)
            self.assertEqual(identity["path"], str(cache.resolve()))
            self.assertEqual(identity["header_sha256"], b.base.digest(cache / "include/nlohmann/json.hpp"))
            for name in ("untracked", "ignored", "CMakeLists.txt"):
                target = cache / name
                original = target.read_text() if target.exists() else None
                target.write_text("modified")
                with self.subTest(name=name), self.assertRaises(b.base.ReentryError):
                    b.verify_json_source(cache)
                if original is None:
                    target.unlink()
                else:
                    target.write_text(original)
            git("update-index", "--assume-unchanged", "CMakeLists.txt")
            with self.assertRaises(b.base.ReentryError):
                b.verify_json_source(cache)
        with self.assertRaises(OSError):
            b.verify_json_source(self.out / "missing-cache")

    def test_json_cache_is_verified_recorded_and_supplied_to_all_six_configures(self):
        cache = b.ROOT / "verification/build/_deps/nlohmann_json-src"
        if not (cache / ".git").exists():
            self.skipTest("local pinned JSON checkout unavailable")
        identity = b.verify_json_source(cache)
        self.assertEqual(identity["commit"], b.JSON_SOURCE_SHA)
        self.args.json_source = cache
        e = b.Experiment(self.args, self.m)
        class StopBeforeTests(Exception):
            pass
        configures = []
        def inspect(cmd, *args, **kwargs):
            if cmd[0] == "ctest":
                raise StopBeforeTests()
            if "-S" in cmd:
                self.assertIn(f"-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON={cache.resolve()}", cmd)
                self.assertEqual(b.pf.load_json(self.out / "json-source.json"), identity)
                configures.append(cmd)
        real_digest = b.base.digest
        def digest(path):
            return real_digest(path) if Path(path).is_relative_to(cache) else "fixture-executable-hash"
        with patch.object(e, "process", side_effect=inspect), patch.object(b.base, "digest", side_effect=digest), self.assertRaises(StopBeforeTests):
            e.build()
        self.assertEqual(len(configures), 6)

    def test_actual_json_cache_configures_without_fetch_population(self):
        cache = b.ROOT / "verification/build/_deps/nlohmann_json-src"
        if not (cache / ".git").exists() or not b.shutil.which("cmake"):
            self.skipTest("local pinned JSON checkout/CMake unavailable")
        identity = b.verify_json_source(cache)
        build = self.out / "offline-verification"
        result = subprocess.run(["cmake", "-S", str(b.ROOT / "verification"), "-B", str(build),
                                 "-DCMAKE_BUILD_TYPE=Release", "-DFETCHCONTENT_FULLY_DISCONNECTED=ON",
                                 f"-DPython3_EXECUTABLE={sys.executable}",
                                 f"-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON={identity['path']}"],
                                text=True, capture_output=True, timeout=30)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertFalse((build / "_deps/nlohmann_json-subbuild").exists())
        self.assertFalse((build / "_deps/nlohmann_json-src").exists())
        self.assertIn(identity["path"], (build / "CMakeCache.txt").read_text())


if __name__ == "__main__":
    unittest.main()
