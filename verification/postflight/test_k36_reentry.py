#!/usr/bin/env python3
"""Failure-contract tests; no GPU, cloud access, or simulated scientific success."""
import copy
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tarfile
import tempfile
import time
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

import k36_reentry as runner

SHA = "a" * 40


class ReentryTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.args = runner.parse_args(["plan", "--out", str(self.root / "output"), "--source-sha", SHA])
        self.width, self.verdict = runner.ROWS[0]
        self.command = runner.campaign_command(self.args, self.width, self.verdict, self.root)
        self.profile = {
            "radii": {"k_sq": 36, "r_inner": 80000000, "r_outer": 80015782, "width": 15782},
            "region": "full-octant", "verdict": "SPANNING", "command": self.command,
            "build": {"commit": SHA, "identity": f"campaign_main_cuda:{SHA}:sm_89", "cuda_arch": "sm_89"},
            "telemetry_level": "audit", "stats_v2": {}, "early_exit_enabled": False,
            "early_exit_taken": False, "tiles": {"active": 2000, "produced": 2000, "ingested": 2000},
        }
        self.manifest = {**self.profile["radii"], "region": "full-octant", "sample_count": 512, "target_tile_samples": 512}
        self.samples = self.root / "samples.jsonl"
        self.samples.write_text('{}\n' * 512)
        self.report = {"status": "SPAN_PROOF_PASS", "errors": [],
                       "detail": {"sample_audit": "PASS", "verdict": "SPANNING"}}

    def tearDown(self):
        self.temp.cleanup()

    def validate(self):
        runner.validate_profile(self.profile, self.manifest, self.samples, self.command, SHA, self.width, self.verdict, "89")

    def test_plan_does_not_create_outputs_or_launch_processes(self):
        with patch.object(subprocess, "Popen", side_effect=AssertionError("execution during plan")), redirect_stdout(io.StringIO()) as out:
            self.assertEqual(runner.main(["plan", "--out", str(self.args.out), "--source-sha", SHA]), 0)
        self.assertFalse(self.args.out.exists())
        plan = json.loads(out.getvalue())
        self.assertEqual([row["width"] for row in plan["rows"]], [15782, 17000, 20000])
        self.assertIn(f"-DGAUSSIAN_MOAT_GIT_COMMIT={SHA}", plan["build_steps"][0][1])

    def test_fresh_output_rejects_stale_report(self):
        self.args.out.mkdir()
        (self.args.out / "report.json").write_text(json.dumps(self.report))
        with self.assertRaises(FileExistsError):
            runner.fresh(self.args.out)
        self.assertEqual(json.loads((self.args.out / "report.json").read_text()), self.report)

    def test_profile_binds_actual_geometry_command_commit_architecture(self):
        self.validate()
        for key, value in [("verdict", "MOAT"), ("command", ["other"]), ("region", "axis"),
                           ("early_exit_enabled", True), ("stats_v2", None)]:
            original = self.profile[key]
            self.profile[key] = value
            with self.subTest(key=key), self.assertRaises(runner.ReentryError):
                self.validate()
            self.profile[key] = original
        for field, value in [("commit", "b" * 40), ("identity", "unknown"), ("cuda_arch", "sm_86")]:
            original = self.profile["build"][field]
            self.profile["build"][field] = value
            with self.subTest(field=field), self.assertRaises(runner.ReentryError):
                self.validate()
            self.profile["build"][field] = original
        self.profile["tiles"]["ingested"] -= 1
        with self.assertRaises(runner.ReentryError):
            self.validate()

    def test_missing_or_short_samples_and_manifest_rejected(self):
        self.samples.write_text('{}\n' * 511)
        with self.assertRaises(runner.ReentryError):
            self.validate()
        self.samples.unlink()
        with self.assertRaises(OSError):
            self.validate()
        self.samples.write_text('{}\n' * 512)
        self.manifest["sample_count"] = 511
        with self.assertRaises(runner.ReentryError):
            self.validate()

    def test_checker_child_error_cannot_be_hidden_by_pass_report(self):
        for child in ({"returncode": 2}, {"returncode": None}, {"returncode": 0, "timed_out": True}):
            with self.subTest(child=child), self.assertRaises(runner.ReentryError):
                runner.accept_report(self.report, "SPANNING", child)

    def test_grade_requires_both_span_proof_and_sample_audit(self):
        runner.accept_report(self.report, "SPANNING", {"returncode": 0})
        for status in ("RUN_CONTRACT_PASS", "TILE_SAMPLE_AUDIT_PASS", "CLAIM_PROOF_MISSING", "MOAT_PROOF_PASS", "REJECT"):
            report = {**self.report, "status": status}
            with self.subTest(status=status), self.assertRaises(runner.ReentryError):
                runner.accept_report(report, "SPANNING", {"returncode": 0})
        report = copy.deepcopy(self.report)
        report["detail"]["sample_audit"] = "NOT_PRESENT"
        with self.assertRaises(runner.ReentryError):
            runner.accept_report(report, "SPANNING", {"returncode": 0})

    def test_moat_acceptance_does_not_claim_negative_proof(self):
        report = {"status": "TILE_SAMPLE_AUDIT_PASS", "errors": [], "detail": {"sample_audit": "PASS", "verdict": "MOAT"}}
        runner.accept_report(report, "MOAT", {"returncode": 0})
        report["status"] = "MOAT_PROOF_PASS"
        with self.assertRaises(runner.ReentryError):
            runner.accept_report(report, "MOAT", {"returncode": 0})

    def test_real_child_failure_keeps_logs_status_and_bundle_without_profile(self):
        fresh = self.root / "run"
        fresh.mkdir()
        with self.assertRaises(runner.ReentryError):
            runner.run_process([sys.executable, "-c", "import sys; print('failure evidence'); sys.exit(7)"],
                               fresh, "campaign", 10, time.monotonic() + 10, timed=False)
        status = json.loads((fresh / "campaign.process.json").read_text())
        self.assertEqual(status["returncode"], 7)
        self.assertGreater(status["elapsed_seconds"], 0)
        archive = runner.collect(fresh)
        with tarfile.open(archive) as bundle:
            self.assertIn("run/campaign.stdout.log", bundle.getnames())
            self.assertIn("run/campaign.process.json", bundle.getnames())
        self.assertIn("campaign.process.json", (fresh / "SHA256SUMS").read_text())

    def test_timeout_keeps_actual_exit_and_rejects(self):
        with self.assertRaisesRegex(runner.ReentryError, "timeout"):
            runner.run_process([sys.executable, "-c", "import time; time.sleep(10)"], self.root,
                               "timeout", .1, time.monotonic() + 5, timed=False)
        status = json.loads((self.root / "timeout.process.json").read_text())
        self.assertTrue(status["timed_out"])
        self.assertLess(status["returncode"], 0)

    def test_rss_soft_guard_records_peak_and_stops_child(self):
        with patch.object(runner, "group_rss", return_value=41 * 2**30), self.assertRaisesRegex(runner.ReentryError, "RSS"):
            runner.run_process([sys.executable, "-c", "import time; time.sleep(10)"], self.root,
                               "rss", 5, time.monotonic() + 5, timed=False)
        self.assertEqual(json.loads((self.root / "rss.process.json").read_text())["peak_group_rss_bytes"], 41 * 2**30)

    def test_timeout_kills_child_which_ignores_term(self):
        code = "import signal,time; signal.signal(signal.SIGTERM, signal.SIG_IGN); print('ready', flush=True); time.sleep(30)"
        with self.assertRaisesRegex(runner.ReentryError, "timeout"):
            runner.run_process([sys.executable, "-c", code], self.root, "ignore-term", .3,
                               time.monotonic() + 3, timed=False)
        self.assertIn("ready", (self.root / "ignore-term.stdout.log").read_text())
        self.assertEqual(json.loads((self.root / "ignore-term.process.json").read_text())["returncode"], -9)

    def test_missing_executable_records_launch_error(self):
        with self.assertRaises(OSError):
            runner.run_process([str(self.root / "does-not-exist")], self.root, "missing", 2,
                               time.monotonic() + 3, timed=False)
        self.assertIsNone(json.loads((self.root / "missing.process.json").read_text())["returncode"])

    def test_source_rejects_wrong_sha(self):
        git = self.root / "repo"
        subprocess.run(["git", "init", "-q", str(git)], check=True)
        subprocess.run(["git", "-C", str(git), "-c", "user.name=test", "-c", "user.email=test@invalid",
                        "commit", "--allow-empty", "-qm", "fixture"], check=True)
        with self.assertRaisesRegex(runner.ReentryError, "HEAD"):
            runner.verify_source(git, SHA)

    def test_cgroup_limit_wins_over_host_memory(self):
        files = {"/proc/meminfo": "MemAvailable: 67108864 kB\n", "/proc/self/cgroup": "0::/\n",
                 "/sys/fs/cgroup/memory.max": str(16 * 2**30), "/sys/fs/cgroup/memory.current": str(2**30)}
        with patch.object(Path, "exists", lambda path: str(path) in files), patch.object(Path, "read_text", lambda path: files[str(path)]):
            self.assertEqual(runner.effective_memory()["effective_available_bytes"], 15 * 2**30)

    def test_existing_cpp_checker_real_report_contract(self):
        checker = runner.ROOT / "verification/build/postflight_check"
        if not checker.is_file():
            self.skipTest("optional local integration: existing C++ checker not built")
        report_path = self.root / "cpp.report.json"
        child = runner.run_process([str(checker), str(runner.ROOT / "verification/postflight/fixtures/tile-sample-audit-pass.json"),
                                    "--report", str(report_path)], self.root, "cpp", 10,
                                   time.monotonic() + 10, timed=False)
        runner.accept_report(json.loads(report_path.read_text()), "MOAT", child)


if __name__ == "__main__":
    unittest.main()
