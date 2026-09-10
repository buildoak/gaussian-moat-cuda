#!/usr/bin/env python3
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Deterministic cost/identity checks. No Vast requests are made."""

import argparse
import datetime as dt
import importlib.util
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[1] / "scripts/k36_vast_deadline_guard.py"
SPEC = importlib.util.spec_from_file_location("deadline_guard", SCRIPT)
guard = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(guard)
NOW = dt.datetime(2026, 9, 10, tzinfo=dt.timezone.utc)
LABEL = "k36-reentry-unique-20260910"


def row(instance_id=123, label=LABEL, state="running"):
    return {"id": instance_id, "label": label, "actual_status": state,
            "intended_status": "stopped" if state == "stopped" else "running"}


class GuardTests(unittest.TestCase):
    def run_guard(self, responses, execute=True, deadline=NOW):
        self.calls = []
        self.sleeps = []
        self.log = io.StringIO()
        clock = [NOW]

        def sleep(seconds):
            self.sleeps.append(seconds)
            clock[0] += dt.timedelta(seconds=seconds)

        def command(args, **kwargs):
            self.calls.append(args)
            self.assertEqual(kwargs["timeout"], 20)
            self.assertFalse(kwargs.get("shell", False))
            self.assertNotIn("--retry", args)
            result = next(responses)
            if isinstance(result, Exception):
                raise result
            return subprocess.CompletedProcess(args, 0, result, "")

        args = argparse.Namespace(instance_id=123, label=LABEL,
                                  deadline_utc=deadline, execute=execute)
        with patch.object(guard.subprocess, "run", side_effect=command), patch("sys.stdout", io.StringIO()):
            return guard.guard(args, self.log, now=lambda: clock[0], sleep=sleep)

    @property
    def stops(self):
        return [cmd for cmd in self.calls if cmd[1] == "stop"]

    def test_exact_identity_stop_and_verification(self):
        self.assertEqual(self.run_guard(iter([
            json.dumps([row()]), json.dumps([row()]), "stopping instance 123.",
            json.dumps([row(state="stopped")]),
        ])), 0)
        self.assertEqual(self.stops, [["vastai", "stop", "instance", "123"]])
        self.assertIn("STOP_CONFIRMED", self.log.getvalue())

    def test_default_dry_run_never_waits_or_stops(self):
        self.assertEqual(self.run_guard(iter([json.dumps([row()])]), execute=False), 0)
        self.assertEqual(self.stops, [])
        self.assertEqual(self.sleeps, [])

    def test_deadline_waits_before_stop(self):
        self.assertEqual(self.run_guard(iter([
            json.dumps([row()]), json.dumps([row(state="stopped")]),
        ]), deadline=NOW + dt.timedelta(seconds=61)), 0)
        self.assertEqual(self.sleeps, [30, 30, 1])
        self.assertIn("ARMED", self.log.getvalue())

    def test_safe_noop_absent_destroyed_stopped(self):
        for rows in ([], [row(state="destroyed")], [row(state="stopped")]):
            with self.subTest(rows=rows):
                self.assertEqual(self.run_guard(iter([json.dumps(rows)])), 0)
                self.assertEqual(self.stops, [])

    def test_wrong_identity_duplicate_label_malformed_fail_closed(self):
        for data in ([row(label="unrelated")], [row(instance_id=456)],
                     [row(), row(instance_id=456)], [row(), row()],
                     [{"id": "123", "label": LABEL}], [row(state="nonsense")],
                     [{"id": 123, "label": LABEL}], {}, None, "malformed"):
            with self.subTest(data=data):
                self.assertEqual(self.run_guard(iter([json.dumps(data)])), 1)
                self.assertEqual(self.stops, [])

    def test_api_error_output_is_not_logged(self):
        self.assertEqual(self.run_guard(iter([subprocess.TimeoutExpired("secret", 20)])), 1)
        self.assertEqual(self.stops, [])
        self.assertNotIn("secret", self.log.getvalue())

    def test_provisioning_or_stopped_pending_start_still_arms(self):
        pending = row(state="stopped")
        pending["intended_status"] = "running"
        for initial in (row(state=None), pending):
            with self.subTest(initial=initial):
                self.assertEqual(self.run_guard(iter([
                    json.dumps([initial]), json.dumps([row(state="stopped")]),
                ]), deadline=NOW + dt.timedelta(seconds=1)), 0)
                self.assertIn("ARMED", self.log.getvalue())
                self.assertEqual(self.sleeps, [1])

    def test_identity_is_rechecked_at_deadline(self):
        self.assertEqual(self.run_guard(iter([
            json.dumps([row()]), *[json.dumps([row(label="changed-label")])] * 3,
        ])), 1)
        self.assertEqual(self.stops, [])
        self.assertEqual(len(self.calls), 4)

    def test_retry_after_timeout_rechecks_identity(self):
        self.assertEqual(self.run_guard(iter([
            json.dumps([row()]), json.dumps([row()]), subprocess.TimeoutExpired("vastai", 20),
            json.dumps([row(label="changed-label")]), json.dumps([row(label="changed-label")]),
        ])), 1)
        self.assertEqual(len(self.stops), 1)

    def test_api_failure_retry_is_bounded(self):
        self.assertEqual(self.run_guard(iter([
            json.dumps([row()]), *[subprocess.TimeoutExpired("vastai", 20)] * 3,
        ])), 1)
        self.assertEqual(len(self.calls), 4)
        self.assertEqual(self.sleeps, [5, 5])
        self.assertEqual(self.stops, [])

    def test_stop_exit_zero_without_state_change_does_not_pass(self):
        responses = [json.dumps([row()])]
        for _ in range(3):
            responses += [json.dumps([row()]), "API refused stop: secret", json.dumps([row()])]
        self.assertEqual(self.run_guard(iter(responses)), 1)
        self.assertEqual(len(self.stops), 3)
        self.assertNotIn("secret", self.log.getvalue())

    def test_deadline_over_ceiling_rejected_without_api(self):
        self.assertEqual(self.run_guard(iter([]), deadline=NOW + dt.timedelta(seconds=5401)), 1)
        self.assertEqual(self.calls, [])

    def test_input_parsers_reject_ambiguous_deadlines_and_ids(self):
        for value in ("2026-09-10", "2026-09-10T12:00:00+04:00", "tomorrow"):
            with self.assertRaises(argparse.ArgumentTypeError):
                guard.deadline_value(value)
        for value in ("0", "-1", "123; ls", "01", "1.2"):
            with self.assertRaises(argparse.ArgumentTypeError):
                guard.instance_id_value(value)
        self.assertEqual(guard.deadline_value("2026-09-10T00:00:00Z"), NOW)

    def test_cli_refuses_existing_or_relative_log_before_guard(self):
        with tempfile.TemporaryDirectory() as directory:
            existing = Path(directory) / "existing.jsonl"
            existing.touch()
            for log in (str(existing), "relative.jsonl"):
                argv = [str(SCRIPT), "--instance-id", "123", "--label", LABEL,
                        "--deadline-utc", NOW.isoformat(), "--log", log, "--execute"]
                with patch("sys.argv", argv), patch("sys.stderr", io.StringIO()), \
                        patch.object(guard, "guard") as run:
                    with self.assertRaises(SystemExit) as error:
                        guard.main()
                    self.assertEqual(error.exception.code, 2)
                    run.assert_not_called()


if __name__ == "__main__":
    unittest.main()
