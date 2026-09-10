#!/usr/bin/env python3
# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Local Vast deadline STOP guard; never destroys an instance or its artifacts.

Use a unique label set at creation, the returned instance ID, and a UTC deadline
no later than creation + 90 minutes. Run with --execute inside LOCAL tmux.
Dry-run (default) checks identity and exits without waiting or stopping.
Stopped instances still incur storage charges: harvest, verify hashes, then
explicitly destroy through the operator workflow. API outages, host failure,
local sleep/shutdown, and clock errors can exceed the intended rental ceiling.
Only installed vastai credentials are used; API output is never logged.
"""

import argparse
import datetime as dt
import json
import re
import subprocess
import time
from pathlib import Path

ATTEMPTS = 3
API_TIMEOUT = 20
RETRY_SECONDS = 5


class GuardError(Exception):
    pass


def utc_now():
    return dt.datetime.now(dt.timezone.utc)


def deadline_value(value):
    try:
        parsed = dt.datetime.fromisoformat(value.replace("Z", "+00:00"))
        if parsed.utcoffset() != dt.timedelta(0):
            raise ValueError
        return parsed
    except ValueError:
        raise argparse.ArgumentTypeError("deadline must be absolute UTC ISO-8601") from None


def instance_id_value(value):
    if not re.fullmatch(r"[1-9][0-9]*", value):
        raise argparse.ArgumentTypeError("instance ID must be a positive integer")
    return int(value)


def vast_call(*args):
    # No shell, API-key argument, or output echo. The process timeout bounds CLI
    # default retries; explicit --retry is broken in the installed CLI (string
    # passed to range), so do not supply that flag.
    try:
        result = subprocess.run(
            ["vastai", *args], capture_output=True,
            text=True, timeout=API_TIMEOUT, check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        raise GuardError("vastai unavailable or timed out") from None
    if result.returncode:
        raise GuardError("vastai returned a nonzero exit status")
    return result.stdout


def inspect_instance(instance_id, label):
    try:
        rows = json.loads(vast_call("show", "instances", "--raw"))
    except (ValueError, TypeError):
        raise GuardError("malformed instances JSON") from None
    if not isinstance(rows, list):
        raise GuardError("instances response is not a list")
    ids = []
    for row in rows:
        if not isinstance(row, dict) or type(row.get("id")) is not int or row["id"] <= 0:
            raise GuardError("invalid instance identity in response")
        ids.append(row["id"])
    if len(ids) != len(set(ids)):
        raise GuardError("duplicate instance IDs")
    targets = [row for row in rows if row["id"] == instance_id]
    labels = [row for row in rows if row.get("label") == label]
    if not targets:
        if labels:
            raise GuardError("expected label belongs to a different instance ID")
        return "absent"
    if len(labels) != 1 or targets[0].get("label") != label:
        raise GuardError("label mismatch or nonunique label")
    target = targets[0]
    # Official CLI schema: null is provisioning; stopped only means our target
    # is settled if the desired state is also stopped (otherwise it may start).
    # https://docs.vast.ai/cli/reference/show-instances
    states = (None, "loading", "running", "stopped", "frozen", "exited",
              "rebooting", "unknown", "offline", "created", "destroyed")
    state = target.get("actual_status")
    if "actual_status" not in target or state not in states:
        raise GuardError("missing or unrecognized actual_status")
    if state == "stopped" and target.get("intended_status") != "stopped":
        return "stopped-pending-start"
    return state


def guard(args, log, now=utc_now, sleep=time.sleep):
    def emit(event, **fields):
        record = {"time_utc": now().isoformat(), "event": event,
                  "instance_id": args.instance_id, **fields}
        line = json.dumps(record, sort_keys=True)
        log.write(line + "\n")
        log.flush()
        print(line, flush=True)

    try:
        if (args.deadline_utc - now()).total_seconds() > 5400:
            raise GuardError("deadline exceeds 90 minutes from now")
        state = inspect_instance(args.instance_id, args.label)
        if state in ("absent", "destroyed", "stopped"):
            emit("NOOP", state=state)
            return 0
        if not args.execute:
            emit("DRY_RUN", label=args.label, deadline_utc=args.deadline_utc.isoformat())
            return 0
        emit("ARMED", label=args.label, deadline_utc=args.deadline_utc.isoformat())
        while (remaining := (args.deadline_utc - now()).total_seconds()) > 0:
            sleep(min(30, remaining))
        for attempt in range(1, ATTEMPTS + 1):
            try:
                # Re-read ID and unique label immediately before EVERY stop,
                # including retries. Never retarget by label.
                state = inspect_instance(args.instance_id, args.label)
                if state in ("absent", "destroyed", "stopped"):
                    emit("NOOP", state=state)
                    return 0
                emit("STOP_REQUEST", attempt=attempt)
                vast_call("stop", "instance", str(args.instance_id))
                # CLI exit status alone does not prove success. Installed CLI
                # prints errors without reliably returning a nonzero status.
                state = inspect_instance(args.instance_id, args.label)
                if state in ("absent", "destroyed", "stopped"):
                    emit("STOP_CONFIRMED", state=state)
                    return 0
                raise GuardError("stop not yet confirmed by actual_status")
            except GuardError as exc:
                emit("ATTEMPT_FAILED", attempt=attempt, reason=str(exc))
                if attempt < ATTEMPTS:
                    sleep(RETRY_SECONDS)
        raise GuardError("bounded retries exhausted; operator intervention required")
    except GuardError as exc:
        emit("FAILED", reason=str(exc))
        return 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--instance-id", required=True, type=instance_id_value)
    parser.add_argument("--label", required=True)
    parser.add_argument("--deadline-utc", required=True, type=deadline_value)
    parser.add_argument("--log", required=True, type=Path, help="fresh absolute JSONL path")
    parser.add_argument("--execute", action="store_true", help="arm future deadline STOP")
    args = parser.parse_args()
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]{7,127}", args.label):
        parser.error("label must be a unique 8-128 character alphanumeric/dot/dash/underscore label")
    if not args.log.is_absolute():
        parser.error("log path must be absolute")
    try:
        with args.log.open("x", encoding="utf-8") as log:
            return guard(args, log)
    except OSError:
        parser.error("cannot create fresh log file; parent directory must exist")


if __name__ == "__main__":
    raise SystemExit(main())
