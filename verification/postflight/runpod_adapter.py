#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///
"""Small operator-side Runpod v2 adapter. Never upload this process's credentials.

Local guards contain spending; they are not a provider-enforced cost cap.
Ambiguous creation is never retried. Explicit placement retries are bounded.
"""

import argparse
import contextlib
import datetime as dt
import fcntl
import hashlib
import json
import math
import os
from pathlib import Path
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid

API = "https://api.runpod.io/v2"
CLOUDS = ("COMMUNITY", "SECURE")
GPU = "NVIDIA GeForce RTX 4090"
SUPPORTED_GPUS = frozenset((GPU, "NVIDIA L40", "NVIDIA L40S", "NVIDIA RTX 6000 Ada Generation",
                          "NVIDIA GeForce RTX 3090", "NVIDIA GeForce RTX 3090 Ti", "NVIDIA A40",
                          "NVIDIA RTX A6000", "NVIDIA A100 80GB PCIe", "NVIDIA A100-SXM4-40GB",
                          "NVIDIA A100-SXM4-80GB", "NVIDIA H100 NVL", "NVIDIA H100 PCIe",
                          "NVIDIA H100 80GB HBM3"))
MAX_HOURLY = 2.02  # All-in running quote; operator checks compute itself is <= $2/hour.
MAX_REQUESTS = 4
HTTP_TIMEOUT = 15
RENTAL_SECONDS = 3600
CLEANUP_SECONDS = 3360
STATES = {"PROVISIONING", "STARTING", "RUNNING", "EXITED", "ERROR", "TERMINATED"}


class AdapterError(Exception):
    pass


class ApiError(AdapterError):
    def __init__(self, status=None, problem=None):
        self.status = status
        self.problem = problem or {}
        # Never expose request headers, upstream bodies, or exception strings.
        super().__init__(f"API HTTP {status}" if status else "API transport/JSON failure")


def safe_problem(raw):
    try:
        data = json.loads(raw)
    except (ValueError, TypeError):
        return {}
    result = {}
    for field in ("type", "title", "detail"):
        value = data.get(field) if isinstance(data, dict) else None
        if isinstance(value, str):
            key = os.environ.get("RUNPOD_API_KEY", "")
            if key:
                value = value.replace(key, "[REDACTED]")
            value = re.sub(r"(?i)bearer\s+[^\s\"']+", "Bearer [REDACTED]", value)
            value = re.sub(r"(?i)((?:api[_-]?key|token|authorization)\s*[=:]\s*)[^\s,;]+", r"\1[REDACTED]", value)
            result[field] = "".join(c for c in value if c.isprintable())[:1000]
    return result


def require(condition, message):
    if not condition:
        raise AdapterError(message)


def stamp(seconds):
    return dt.datetime.fromtimestamp(seconds, dt.timezone.utc).isoformat()


def emit(event, **fields):
    print(json.dumps({"event": event, "time": stamp(time.time()), **fields}, sort_keys=True), flush=True)


def api_call(method, path, body=None):
    key = os.environ.get("RUNPOD_API_KEY")
    require(bool(key), "RUNPOD_API_KEY must be injected into operator environment")
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(API + path, data=data, method=method,
                                     headers={"Authorization": "Bearer " + key,
                                              "Content-Type": "application/json",
                                              "User-Agent": "gaussian-moat-runpod/1"})
    try:
        with urllib.request.urlopen(request, timeout=HTTP_TIMEOUT) as response:
            raw = response.read(2_000_001)
            require(len(raw) <= 2_000_000, "API response too large")
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as exc:
        status = exc.code
        try:
            problem = safe_problem(exc.read(65536))
        except (OSError, ValueError):
            problem = {}
        exc.close()
        raise ApiError(status, problem) from None
    except (OSError, ValueError, TimeoutError):
        raise ApiError() from None


def save(path, state):
    temp = path.with_name(path.name + ".pending")
    fd = os.open(temp, os.O_CREAT | os.O_TRUNC | os.O_WRONLY, 0o600)
    with os.fdopen(fd, "w") as stream:
        json.dump(state, stream, sort_keys=True, indent=2)
        stream.flush()
        os.fsync(stream.fileno())
    os.replace(temp, path)
    fd = os.open(path.parent, os.O_RDONLY)
    try:
        os.fsync(fd)
    finally:
        os.close(fd)


@contextlib.contextmanager
def locked(path):
    require(path.is_absolute(), "state path must be absolute")
    fd = os.open(str(path) + ".lock", os.O_CREAT | os.O_RDWR, 0o600)
    with os.fdopen(fd, "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def load(path):
    state = json.loads(path.read_text())
    require(state.get("schema") in (1, 2, 3) and set(state.get("pods", {})) == set(CLOUDS), "invalid campaign state")
    if state["schema"] == 1:
        require(state["budget"] == 1.50, "campaign limits changed")
    else:
        validate_limits(state["budget"], {c: e["rate"] for c, e in state["pods"].items()}, state["extra_reserve"],
                        state["prior_spend"] if state["schema"] == 3 else None)
        limits = {"budget": state["budget"], "duration": state["duration"], "extra_reserve": state["extra_reserve"]}
        if state["schema"] == 3:
            limits["prior_spend"] = state["prior_spend"]
        require(state["limits_sha256"] == digest(limits), "campaign limits changed")
    require(state["duration"] == RENTAL_SECONDS, "campaign limits changed")
    prior_spend = state["prior_spend"] if state["schema"] == 3 else 0
    require(sum(e["rate"] for e in state["pods"].values()) + state["extra_reserve"] + prior_spend ==
            state["forecast"] <= state["budget"], "campaign forecast changed")
    for cloud, entry in state["pods"].items():
        validate_payload(entry["payload"], cloud)
        if state["schema"] == 1:
            require(entry["payload"]["gpu"]["id"] == GPU, "legacy campaign GPU changed")
            require(entry["payload"]["gpu"]["minRamPerGpu"] >= 64, "legacy RAM placement filter must be at least 64GB")
        require(hashlib.sha256(json.dumps(entry["payload"], sort_keys=True).encode()).hexdigest() == entry["payload_sha256"], "create payload changed after planning")
        if state["schema"] >= 2:
            require(len(entry["attempts"]) <= MAX_REQUESTS, "create attempt limit exceeded")
            require(digest(entry["planned_payload"]) == entry["planned_payload_sha256"], "original payload changed")
            for attempt in entry["attempts"]:
                require(digest(attempt["request"]) == attempt["payload_sha256"], "attempt payload changed")
    if state["t0"] is not None:
        require(state["deadline"] == state["t0"] + RENTAL_SECONDS and
                state["cleanup_at"] == state["t0"] + CLEANUP_SECONDS, "campaign deadline changed")
    return state


def validate_payload(payload, cloud):
    require(isinstance(payload, dict), "payload must be an object")
    require(payload.get("cloud") == cloud, "payload cloud mismatch")
    gpu = payload.get("gpu", {})
    require(gpu.get("id") in SUPPORTED_GPUS and gpu.get("count") == 1, "exactly one supported GPU required")
    require(type(gpu.get("minRamPerGpu")) is int and gpu["minRamPerGpu"] >= 52,
            "RAM placement filter must be at least 52GB; verify 48GiB effective remotely")
    require(re.fullmatch(r"[^\s]+@sha256:[0-9a-f]{64}", payload.get("image", "")), "digest-pinned image required")
    require(payload.get("startSsh") is True and payload.get("ports") == ["22/tcp"], "direct SSH required; expose only 22/tcp")
    require(not payload.get("templateId") and not payload.get("registry"), "explicit public image required; no template inheritance")
    require(not payload.get("startJupyter") and not payload.get("globalNetworking"), "unrequested services disabled")
    mounts = payload.get("mounts", {})
    require(set(mounts) == {"persistent"} and mounts["persistent"].get("path") == "/workspace" and
            type(mounts["persistent"].get("size")) is int and mounts["persistent"]["size"] >= 40,
            "40GB+ host-local /workspace required; no independent volumes")
    require(type(payload.get("disk")) is int and payload["disk"] >= 10, "container disk must be explicit")
    env = payload.get("env", {})
    require(isinstance(env, dict) and set(env) <= {"PUBLIC_KEY", "SSH_PUBLIC_KEY"}, "only SSH public keys allowed in Pod environment")
    for value in env.values():
        require(isinstance(value, str) and all(line.startswith(("ssh-ed25519 ", "ssh-rsa ", "ecdsa-sha2-"))
                for line in value.splitlines()) and bool(value.strip()), "SSH environment must contain public keys")
    allowed = {"name", "cloud", "image", "gpu", "disk", "mounts", "ports", "startSsh", "startJupyter",
               "env", "entrypoint", "cmd", "args", "globalNetworking", "dataCenterIds"}
    require(set(payload) <= allowed, "unapproved create payload fields")


def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True).encode()).hexdigest()


def validate_limits(budget, rates, reserve, prior_spend=None):
    cumulative = prior_spend is not None
    maximum_budget = 6.00 if cumulative else 4.00
    require(type(budget) in (int, float) and math.isfinite(budget) and 0 < budget <= maximum_budget,
            "positive budget required; maximum $6 with explicit prior spend, otherwise $4")
    require(type(reserve) in (int, float) and math.isfinite(reserve) and reserve >= 0.10,
            "at least $0.10 explicit fee reserve required")
    prior_spend = prior_spend if cumulative else 0
    require(type(prior_spend) in (int, float) and math.isfinite(prior_spend) and prior_spend >= 0,
            "finite nonnegative prior spend required")
    maximum_rate = budget - prior_spend - reserve if cumulative else MAX_HOURLY
    require(set(rates) == set(CLOUDS) and
            all(type(r) in (int, float) and math.isfinite(r) and 0 < r <= maximum_rate for r in rates.values()),
            "positive finite all-in hourly quotes within the campaign's rate ceiling required")
    require(sum(rates.values()) + reserve + prior_spend <= budget,
            "prior spend plus two-host forecast and reserve exceeds campaign budget")


def make_plan(path, payloads, rates, reserve, budget=1.50, prior_spend=None):
    validate_limits(budget, rates, reserve, prior_spend)
    campaign = "gm-" + uuid.uuid4().hex[:16]
    pods = {}
    for cloud in CLOUDS:
        payload = dict(payloads[cloud])
        validate_payload(payload, cloud)
        payload["name"] = campaign + "-" + cloud.lower()
        pods[cloud] = {"payload": payload, "rate": rates[cloud], "phase": "PLANNED", "id": None,
                       "requested_at": None, "attempts": [], "ram_retry_used": False,
                       "planned_payload": json.loads(json.dumps(payload)), "planned_payload_sha256": digest(payload),
                       "payload_sha256": hashlib.sha256(json.dumps(payload, sort_keys=True).encode()).hexdigest()}
    state = {"schema": 2, "campaign": campaign, "budget": budget, "duration": RENTAL_SECONDS,
             "limits_sha256": digest({"budget": budget, "duration": RENTAL_SECONDS, "extra_reserve": reserve}),
             "extra_reserve": reserve, "forecast": sum(rates.values()) + reserve,
             "t0": None, "deadline": None, "cleanup_at": None, "guard": None, "pods": pods}
    if prior_spend is not None:
        state.update(schema=3, prior_spend=prior_spend, forecast=state["forecast"] + prior_spend,
                     limits_sha256=digest({"budget": budget, "duration": RENTAL_SECONDS,
                                           "extra_reserve": reserve, "prior_spend": prior_spend}))
    with locked(path):
        require(not path.exists(), "state already exists; reuse its immutable campaign")
        save(path, state)
    return state


def list_all_pods(api=api_call):
    rows, cursor, seen = [], None, set()
    for _ in range(100):
        suffix = "?limit=100" + ("&cursor=" + urllib.parse.quote(cursor, safe="") if cursor else "")
        code, page = api("GET", "/pods" + suffix)
        require(code == 200 and isinstance(page, dict) and isinstance(page.get("pods"), list), "invalid Pod inventory")
        rows.extend(page["pods"])
        pagination = page.get("pagination", {})
        require(type(pagination.get("hasNextPage")) is bool, "missing pagination contract")
        if not pagination["hasNextPage"]:
            require(all(isinstance(r, dict) and isinstance(r.get("id"), str) for r in rows), "invalid inventory identity")
            require(len({r["id"] for r in rows}) == len(rows), "duplicate inventory IDs")
            return rows
        cursor = pagination.get("nextCursor")
        require(isinstance(cursor, str) and cursor and cursor not in seen, "invalid/repeating pagination cursor")
        seen.add(cursor)
    raise AdapterError("inventory pagination exceeded bound")


def verify_identity(row, entry):
    require(isinstance(row, dict), "invalid Pod object")
    require(isinstance(row.get("id"), str) and re.fullmatch(r"[A-Za-z0-9_-]+", row["id"]), "invalid Pod ID")
    if entry["id"] is not None:
        require(row["id"] == entry["id"], "Pod ID mismatch")
    payload = entry["payload"]
    require(row.get("name") == payload["name"] and row.get("cloud") == payload["cloud"] and
            row.get("image") == payload["image"], "Pod name/cloud/image mismatch")
    require(row.get("gpu", {}).get("id") == payload["gpu"]["id"] and row["gpu"].get("count") == 1, "Pod GPU mismatch")
    require(row.get("status") in STATES and not row.get("cluster"), "invalid Pod state/ownership")
    require(not row.get("mounts", {}).get("network"), "unexpected independent volume")
    try:
        created = dt.datetime.fromisoformat(row["createdAt"].replace("Z", "+00:00")).timestamp()
    except (KeyError, TypeError, ValueError):
        raise AdapterError("invalid Pod creation time") from None
    require(entry["requested_at"] is not None and entry["requested_at"] - 60 <= created <= entry["requested_at"] + RENTAL_SECONDS,
            "Pod creation time outside request window")
    return row


def ssh_endpoint(row):
    direct = row.get("ssh", {}).get("direct")
    if row.get("status") != "RUNNING" or not direct:
        return None
    require(isinstance(direct.get("host"), str) and re.fullmatch(r"[A-Za-z0-9.:-]+", direct["host"]), "invalid SSH hostname")
    require(type(direct.get("port")) is int and 1 <= direct["port"] <= 65535, "invalid SSH port")
    require(isinstance(direct.get("username"), str) and re.fullmatch(r"[A-Za-z_][A-Za-z0-9_-]*", direct["username"]), "invalid SSH username")
    return {key: direct[key] for key in ("host", "port", "username")}


def reconcile(state, api=api_call):
    rows = list_all_pods(api)
    for entry in state["pods"].values():
        if entry["phase"] == "PLANNED":
            continue
        matches = [r for r in rows if r.get("name") == entry["payload"]["name"]]
        require(len(matches) <= 1, "multiple Pods share campaign name; manual exact-resource resolution required")
        if matches:
            row = verify_identity(matches[0], entry)
            require(entry["phase"] != "TERMINATED", "terminated identity reappeared")
            entry["id"] = row["id"]
            entry["phase"] = "TRACKED"
            entry["status"] = row["status"]
            entry["ssh"] = ssh_endpoint(row)
            entry.pop("error_status", None)
            entry.pop("problem", None)
            entry["gpu_memory_gb"] = row.get("gpu", {}).get("memory")
            entry["actual_cost_hourly"] = row.get("cost")
            cost = row.get("cost")
            entry["price_exceeded"] = not (type(cost) in (int, float) and math.isfinite(cost) and 0 <= cost <= entry["rate"])
        elif entry["id"] is not None and entry["phase"] != "TERMINATED":
            try:
                _, row = api("GET", "/pods/" + entry["id"])
                verify_identity(row, entry)
                raise AdapterError("Pod missing from inventory but GET still returns it")
            except ApiError as exc:
                if exc.status != 404:
                    raise
                entry["phase"] = "TERMINATED"
                entry["ssh"] = None
    return state


def guard_live(state, now):
    record = state.get("guard") or {}
    require(type(record.get("pid")) is int and 0 <= now - record.get("heartbeat", 0) <= 30, "independent guard is not freshly armed")
    require(record.get("healthy") is True and record.get("errors") == [], "guard has not confirmed error-free inventory access")
    success = record.get("last_success")
    require(type(success) in (int, float) and math.isfinite(success) and
            0 <= now - success <= 30 and success <= record["heartbeat"],
            "guard inventory reconciliation is stale or absent")
    try:
        os.kill(record["pid"], 0)
    except OSError:
        raise AdapterError("independent guard process is absent") from None


def create_once(path, cloud, api=api_call, now=time.time, retry_rejected_ram64=False,
                retry_payload=None, retry_hourly=None):
    with locked(path):
        state = load(path)
        current = now()
        guard_live(state, current)
        entry = state["pods"][cloud]
        require(not (retry_rejected_ram64 and retry_payload is not None), "choose only one explicit retry mode")
        require((retry_payload is None) == (retry_hourly is None), "placement retry requires payload and all-in hourly quote")
        if retry_rejected_ram64 or retry_payload is not None:
            require(entry["phase"] == "REJECTED" and entry.get("error_status") == 400 and entry["id"] is None,
                    "retry requires a definitively rejected HTTP400 with no allocated ID")
            require(len(entry["attempts"]) < MAX_REQUESTS, "at most four explicit create requests per cloud")
            if retry_rejected_ram64:
                require(not entry["ram_retry_used"] and entry["payload"]["gpu"]["minRamPerGpu"] == 128,
                        "only one explicit 128-to-64GB retry is allowed")
                replacement = json.loads(json.dumps(entry["payload"]))
                replacement["gpu"]["minRamPerGpu"] = 64
            else:
                require(state["schema"] >= 2, "legacy campaigns do not allow placement substitution")
                replacement = json.loads(json.dumps(retry_payload))
                replacement["name"] = entry["payload"]["name"]
                validate_payload(replacement, cloud)
                def fixed_fields(body):
                    fixed = json.loads(json.dumps(body))
                    fixed.pop("dataCenterIds", None)
                    fixed["gpu"].pop("id", None)
                    fixed["gpu"].pop("minRamPerGpu", None)
                    return fixed
                require(fixed_fields(replacement) == fixed_fields(entry["payload"]),
                        "placement retry may change only GPU, RAM filter, data centers and quote")
                rates = {c: e["rate"] for c, e in state["pods"].items()}
                rates[cloud] = retry_hourly
                validate_limits(state["budget"], rates, state["extra_reserve"],
                                state["prior_spend"] if state["schema"] == 3 else None)
            rows = list_all_pods(api)
            require(not any(row.get("name") == entry["payload"]["name"] for row in rows), "rejected create has a matching Pod; reconcile instead")
            entry["payload"] = replacement
            entry["payload_sha256"] = digest(replacement)
            if retry_rejected_ram64:
                entry["ram_retry_used"] = True
            else:
                entry["rate"] = retry_hourly
                state["forecast"] = (sum(e["rate"] for e in state["pods"].values()) + state["extra_reserve"] +
                                     (state["prior_spend"] if state["schema"] == 3 else 0))
            current = now()
            guard_live(state, current)
        else:
            require(entry["phase"] == "PLANNED", "create already attempted; reconcile, never retry POST")
        # Each schema2/3 cloud owns one budgeted slot. A pending peer cannot make
        # this cloud duplicate a Pod: this target is either never attempted or
        # definitively rejected and checked absent above. A PENDING target never
        # reaches this point.
        require(not any(e["phase"] == "PENDING" for e in state["pods"].values()) or
                (state["schema"] >= 2 and entry["phase"] in ("PLANNED", "REJECTED")),
                "resolve ambiguous creation before another placement retry")
        require(not any(e.get("price_exceeded") for e in state["pods"].values()), "quoted price exceeded")
        if state["t0"] is None:
            state.update(t0=current, deadline=current + RENTAL_SECONDS, cleanup_at=current + CLEANUP_SECONDS)
        require(state["t0"] <= current < state["t0"] + 300, "creation only permitted in original first five minutes")
        # Save the attempt BEFORE any possible network side effect, including DNS.
        entry.update(phase="PENDING", requested_at=current)
        attempt = {"requested_at": current, "payload_sha256": entry["payload_sha256"],
                   "rate": entry["rate"],
                   "request": json.loads(json.dumps(entry["payload"]))}
        entry["attempts"].append(attempt)
        save(path, state)
        try:
            code, row = api("POST", "/pods", entry["payload"])
            require(code == 201, "unexpected create status; reconcile without retry")
            verify_identity(row, entry)
            entry.update(id=row["id"], phase="TRACKED", status=row["status"], ssh=ssh_endpoint(row))
            entry.pop("error_status", None)
            entry.pop("problem", None)
            entry["gpu_memory_gb"] = row.get("gpu", {}).get("memory")
            entry["actual_cost_hourly"] = row.get("cost")
            attempt.update(response_status=201, id=row["id"])
            cost = row.get("cost")
            entry["price_exceeded"] = not (type(cost) in (int, float) and math.isfinite(cost) and 0 <= cost <= entry["rate"])
        except ApiError as exc:
            attempt.update(error_status=exc.status, problem=exc.problem)
            entry.update(error_status=exc.status, problem=exc.problem)
            if exc.status == 400:
                entry["phase"] = "REJECTED"
            raise
        finally:
            save(path, state)
        return state


def terminate_entry(entry, api=api_call):
    if entry["phase"] in ("PLANNED", "TERMINATED", "REJECTED"):
        return
    require(entry["id"] is not None, "create unresolved; inventory reconciliation required")
    path = "/pods/" + entry["id"]
    try:
        code, row = api("GET", path)
        require(code == 200, "unexpected Pod read status")
        verify_identity(row, entry)
        require("terminate" in row.get("actions", []), "termination not currently allowed")
        code, _ = api("POST", path + "/action", {"action": "terminate"})
        require(code == 204, "termination not acknowledged")
    except ApiError as exc:
        if exc.status != 404:
            raise
    # Both observations are required; 204 by itself is not delivery evidence.
    try:
        api("GET", path)
    except ApiError as exc:
        if exc.status != 404:
            raise
    else:
        raise AdapterError("termination not yet confirmed by GET")
    rows = list_all_pods(api)
    require(not any(r["id"] == entry["id"] or r.get("name") == entry["payload"]["name"] for r in rows), "terminated Pod still in inventory")
    entry.update(phase="TERMINATED", status="TERMINATED", ssh=None)


def cleanup_state(state, api=api_call):
    errors = []
    try:
        reconcile(state, api)
    except AdapterError as exc:
        errors.append(str(exc))
    for cloud, entry in state["pods"].items():
        try:
            terminate_entry(entry, api)
        except AdapterError as exc:
            errors.append(cloud + ": " + str(exc))
    return errors


def summary(state):
    return {"campaign": state["campaign"], "t0": state["t0"], "deadline": state["deadline"],
            "budget_usd": state["budget"], "prior_spend_usd": state.get("prior_spend", 0),
            "cleanup_at": state["cleanup_at"], "forecast_usd": state["forecast"],
            "guard": state["guard"], "pods": {c: {k: e.get(k) for k in
            ("phase", "id", "status", "ssh", "price_exceeded", "payload_sha256", "gpu_memory_gb",
             "actual_cost_hourly", "error_status", "problem", "ram_retry_used")} for c, e in state["pods"].items()}}


def guard(path, api=api_call, now=time.time, monotonic=time.monotonic, sleep=time.sleep):
    # An exclusive lifetime lock prevents two independent guards claiming health.
    lease = Path(str(path) + ".guard")
    fd = os.open(lease, os.O_CREAT | os.O_RDWR, 0o600)
    with os.fdopen(fd, "w") as stream:
        try:
            fcntl.flock(stream, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise AdapterError("campaign guard already running") from None
        wall_anchor, mono_anchor = now(), monotonic()
        armed = False
        while True:
            # Clock rollback cannot grant additional time to this process.
            current = max(now(), wall_anchor + monotonic() - mono_anchor)
            with locked(path):
                state = load(path)
                previous = (state.get("guard") or {}).get("heartbeat", 0)
                if current < previous:
                    # Restart after wall-clock rollback: advance from the last
                    # durable heartbeat, rather than freezing there until the
                    # wall clock catches up and granting extra paid time.
                    current = wall_anchor = previous
                    mono_anchor = monotonic()
                last_success = (state.get("guard") or {}).get("last_success")
                state["guard"] = {"pid": os.getpid(), "heartbeat": current, "healthy": False,
                                  "last_success": last_success, "errors": []}
                errors = []
                try:
                    reconcile(state, api)
                    state["guard"]["healthy"] = True
                    state["guard"]["last_success"] = current
                except AdapterError as exc:
                    errors.append(str(exc))
                due = state["t0"] is not None and current >= state["cleanup_at"]
                overpriced = any(e.get("price_exceeded") for e in state["pods"].values())
                if due or overpriced:
                    errors.extend(cleanup_state(state, api))
                state["guard"]["errors"] = errors
                if errors:
                    state["guard"]["healthy"] = False
                    armed = False
                save(path, state)
                if not armed and state["guard"]["healthy"]:
                    emit("ARMED", campaign=state["campaign"], pid=os.getpid())
                    armed = True
                if errors:
                    emit("GUARD_RETRY", errors=errors)
                attempted = [e for e in state["pods"].values() if e["phase"] != "PLANNED"]
                if attempted and all(e["phase"] in ("TERMINATED", "REJECTED") for e in attempted) and (due or overpriced or all(e["phase"] == "TERMINATED" for e in state["pods"].values())):
                    emit("CLEANUP_CONFIRMED", **summary(state))
                    return 0
                if state["deadline"] is not None and current >= state["deadline"]:
                    emit("DEADLINE_EXCEEDED", **summary(state))
                    # Keep trying exact-resource cleanup; do not abandon paid Pods.
            sleep(5)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=("plan", "create", "reconcile", "inspect", "guard", "cleanup"))
    parser.add_argument("--state", type=Path, required=True)
    parser.add_argument("--cloud", choices=CLOUDS)
    parser.add_argument("--community-payload", type=Path)
    parser.add_argument("--secure-payload", type=Path)
    parser.add_argument("--community-hourly", type=float)
    parser.add_argument("--secure-hourly", type=float)
    parser.add_argument("--extra-reserve", type=float, default=0.20)
    parser.add_argument("--budget", type=float, default=1.50, help="total ceiling: up to $6 with --prior-spend, otherwise $4 (default $1.50)")
    parser.add_argument("--prior-spend", type=float, help="explicit conservative prior campaign charges; enables cumulative budget accounting")
    parser.add_argument("--retry-payload", type=Path, help="explicit placement replacement after definitive HTTP400")
    parser.add_argument("--retry-hourly", type=float, help="replacement all-in hourly quote within saved campaign limits")
    parser.add_argument("--retry-rejected-ram64", action="store_true", help="one explicit retry after reviewed HTTP400 and empty inventory; never ambiguous creates")
    args = parser.parse_args(argv)
    try:
        require(args.state.is_absolute() and args.state.parent.is_dir(), "state requires existing absolute parent directory")
        if args.command == "plan":
            require(all((args.community_payload, args.secure_payload, args.community_hourly, args.secure_hourly)), "plan requires both payload files and hourly quotes")
            state = make_plan(args.state, {"COMMUNITY": json.loads(args.community_payload.read_text()),
                "SECURE": json.loads(args.secure_payload.read_text())},
                {"COMMUNITY": args.community_hourly, "SECURE": args.secure_hourly}, args.extra_reserve,
                args.budget, args.prior_spend)
        elif args.command == "create":
            require(args.cloud is not None, "create requires --cloud")
            state = create_once(args.state, args.cloud, retry_rejected_ram64=args.retry_rejected_ram64,
                                retry_payload=json.loads(args.retry_payload.read_text()) if args.retry_payload else None,
                                retry_hourly=args.retry_hourly)
        elif args.command == "guard":
            return guard(args.state)
        else:
            with locked(args.state):
                state = load(args.state)
                errors = []
                if args.command == "reconcile":
                    reconcile(state)
                elif args.command == "cleanup":
                    errors = cleanup_state(state)
                save(args.state, state)
                emit("STATE", **summary(state))
                if errors:
                    raise AdapterError("; ".join(errors))
                return 0
        emit("STATE", **summary(state))
        return 0
    except ApiError as exc:
        emit("FAILED", reason=str(exc), status=exc.status, problem=exc.problem)
        return 1
    except AdapterError as exc:
        emit("FAILED", reason=str(exc))
        return 1
    except (OSError, ValueError, TypeError, KeyError):
        # No raw exception / local payload content / provider body escapes CLI.
        emit("FAILED", reason="operation failed; inspect campaign state and reconcile before proceeding")
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
