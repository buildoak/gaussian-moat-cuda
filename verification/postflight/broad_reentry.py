#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""One-hour K26..K40 static-annulus experiment. No cloud lifecycle actions."""
from __future__ import annotations

import argparse
import copy
from datetime import datetime
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import subprocess
import sys
import threading
import time

sys.dont_write_bytecode = True
import k36_reentry as base
import postflight_orchestrate as pf

ROOT = base.ROOT
MANIFEST = Path(__file__).with_name("broad_bundle.json")
RUNPOD_MANIFEST = Path(__file__).with_name("runpod_bundle.json")
BZ_ERRORS = {"bz.checked must be true", "bz.clean must be true", "bz.override_used must be false"}
QUOTA_ERRORS = {"sample_audit.status must be PASS", "sample_count below minimum: got 0 expected >= 512",
                "sample_audit.manifest missing", "sample_audit quotas/class_counts missing or empty"}
PROFILE_PATH_ERRORS = {"profile.stats_v2.sample_manifest_path must not be empty",
                       "profile.stats_v2.tile_sample_path must not be empty"}
JSON_SOURCE_SHA = "9cca280a4d0ccf0c08f47a99aa71d1b0e52f8d03"  # nlohmann/json v3.11.3
DEFAULT_GPU = "NVIDIA GeForce RTX 4090"
# Exact nvidia-smi names; deliberately excludes Blackwell (CUDA 12.4 image).
GPU_ARCHITECTURES = {
    DEFAULT_GPU: "89", "NVIDIA L40": "89", "NVIDIA L40S": "89",
    "NVIDIA RTX 6000 Ada Generation": "89",
    "NVIDIA GeForce RTX 3090": "86", "NVIDIA GeForce RTX 3090 Ti": "86",
    "NVIDIA A40": "86", "NVIDIA RTX A6000": "86",
    "NVIDIA A100 80GB PCIe": "80", "NVIDIA A100-SXM4-40GB": "80",
    "NVIDIA A100-SXM4-80GB": "80",
    "NVIDIA H100 NVL": "90", "NVIDIA H100 PCIe": "90",
    "NVIDIA H100 80GB HBM3": "90",
}


def gpu_architecture(expected_gpu):
    base.require(expected_gpu in GPU_ARCHITECTURES, "unsupported expected GPU")
    return GPU_ARCHITECTURES[expected_gpu]


def verify_json_source(path):
    path = Path(path).resolve(strict=True)
    identity = base.verify_source(path, JSON_SOURCE_SHA)
    def git(*args):
        return subprocess.check_output(["git", "-C", str(path), *args], text=True, timeout=30).strip()
    base.require(Path(git("rev-parse", "--show-toplevel")).resolve() == path, "JSON source must be checkout root")
    base.require(not git("status", "--porcelain", "--untracked-files=all", "--ignored"), "JSON source has untracked/ignored modifications")
    base.require(all(line.startswith("H ") for line in git("ls-files", "-v").splitlines()),
                 "JSON source has assume-unchanged/skip-worktree entries")
    return {**identity, "path": str(path), "tree": git("rev-parse", "HEAD^{tree}"),
            "cmake_sha256": base.digest(path / "CMakeLists.txt"),
            "header_sha256": base.digest(path / "include/nlohmann/json.hpp")}


def load_manifest(path=MANIFEST):
    m = pf.load_json(path)
    base.require(m.get("mode") == "static-annulus" and m.get("schema_version") == 1, "invalid experiment manifest")
    rows = m["geometries"]
    base.require(len(rows) == 9 and len({r["id"] for r in rows}) == 9, "nine unique geometries required")
    base.require({r["k_sq"] for r in rows} == {26, 32, 34, 36, 40}, "incorrect K coverage")
    for r in rows:
        base.require(r["r_outer"] > r["r_inner"] > 0 and r["expected"] in {"MOAT", "SPANNING"}, "invalid geometry")
        base.require(type(r["sample_seed"]) is int and 0 <= r["sample_seed"] < 2**64, "invalid seed")
        if "pair_order" in r:
            base.require(set(r["pair_order"]) == {"profile-ee", "profile-full"} and len(r["pair_order"]) == 2, "invalid pair")
    base.require(len(schedule(m)) == 19 and sum(r["required"] for r in schedule(m)) == 11, "expected 19 executions, 11 required")
    base.require((m["build_seconds"], m["admit_until_seconds"], m["kill_at_seconds"], m["seal_by_seconds"]) == (900, 3000, 3300, 3600), "experiment deadlines changed")
    return m


def schedule(manifest):
    if manifest.get("bundle") == "runpod":
        return copy.deepcopy(manifest["execution_order"])
    core, optional = [], []
    for geometry in manifest["geometries"]:
        core.append({**geometry, "variant": "audit", "required": True})
        if "pair_order" in geometry:
            pair = [{**geometry, "variant": variant, "required": bool(geometry.get("required_pair"))}
                    for variant in geometry["pair_order"]]
            (core if geometry.get("required_pair") else optional).extend(pair)
    return core + optional


def load_runpod_manifest(path=RUNPOD_MANIFEST):
    """Frozen selection over existing geometries; scientific flags stay owned above."""
    selection = pf.load_json(path)
    expected = {"schema_version": 1, "mode": "static-annulus",
                "required": ["k36-span/audit", "k36-lower-moat/audit", "k34-span/audit",
                             "k34-span/profile-ee", "k34-span/profile-full", "k32-span/audit",
                             "k32-span/profile-full", "k32-span/profile-ee"],
                "optional": ["k36-span/profile-full", "k36-span/profile-ee", "k26-span/audit",
                             "k26-span/profile-ee", "k26-span/profile-full", "k40-span/audit",
                             "k40-span/profile-ee", "k40-span/profile-full"]}
    base.require(selection == expected, "Runpod frozen selection changed")
    m = load_manifest()
    available = {row_id(r): r for r in schedule(m)}
    m["bundle"] = "runpod"
    m["execution_order"] = [{**copy.deepcopy(available[name]), "required": required}
                            for key, required in (("required", True), ("optional", False))
                            for name in selection[key]]
    m["verification_test_regex"] = m["verification_test_regex"].replace(
        "boundary_semantics_test|", "boundary_semantics_test|boundary_semantics_assertion_contract|")
    return m


def parse_utc(value):
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
        base.require(parsed.tzinfo is not None and parsed.utcoffset().total_seconds() == 0,
                     "deadline must explicitly specify UTC")
        return parsed.timestamp()
    except (ValueError, AttributeError, TypeError) as exc:
        raise base.ReentryError("deadline must be an ISO-8601 UTC timestamp") from exc


def deadline_identity(args):
    campaign = getattr(args, "campaign_deadline_utc", None)
    seal = getattr(args, "seal_deadline_utc", None)
    if getattr(args, "bundle", "vast") != "runpod":
        base.require(campaign is None and seal is None, "absolute deadlines require --bundle runpod")
        return None
    base.require(campaign is not None and seal is not None, "Runpod requires campaign and seal UTC deadlines")
    campaign, seal = parse_utc(campaign), parse_utc(seal)
    base.require(seal - campaign == 480, "Runpod seal deadline must be campaign deadline plus eight minutes")
    return {"campaign_deadline_unix": campaign, "seal_deadline_unix": seal,
            "create_request_unix": campaign - 2880, "build_deadline_unix": campaign - 1680}


def operational_overrides(args):
    overrides = {}
    for name, maximum in (("repair_build_seconds", 300), ("lower_moat_timeout_seconds", 900),
                          ("optional_build_seconds", 300)):
        value = getattr(args, name, None)
        if value is not None:
            base.require(getattr(args, "bundle", "vast") == "runpod", "operational repair limits require --bundle runpod")
            base.require(type(value) is int and 1 <= value <= maximum, f"{name} must be in 1..{maximum}")
            overrides[name] = value
    return overrides


def apply_operational_overrides(manifest, overrides):
    if not overrides:
        return manifest
    manifest = copy.deepcopy(manifest)
    manifest["operational_overrides"] = overrides.copy()
    if "lower_moat_timeout_seconds" in overrides:
        rows = [r for r in manifest["execution_order"] if row_id(r) == "k36-lower-moat/audit"]
        base.require(len(rows) == 1, "one selected lower K36 audit required")
        rows[0]["audit_cap"] = overrides["lower_moat_timeout_seconds"]
    return manifest


def row_id(row):
    return row["id"] + "/" + row["variant"]


def command(out, row, manifest):
    folder = out / "rows" / row_id(row)
    cmd = [str(out / f"build-k{row['k_sq']}/campaign_main_cuda"), "--k-sq", str(row["k_sq"]),
           "--r-inner", str(row["r_inner"]), "--r-outer", str(row["r_outer"]), "--region", "full-octant",
           "--chunk-size", str(manifest["chunk_size"]), "--telemetry", "audit" if row["variant"] == "audit" else "profile",
           "--profile", str(folder / "profile.json")]
    if row["variant"] != "profile-ee":
        cmd += ["--no-early-exit"]
    if row["k_sq"] != 36:
        cmd += ["--allow-uncertified-boundary-band"]
    if row["variant"] == "audit":
        cmd += ["--tile-sample-count", "512", "--sample-seed", str(row["sample_seed"]),
                "--sample-manifest", str(folder / "samples.manifest.json"), "--tile-sample-out", str(folder / "samples.tiles.jsonl")]
        if row.get("certificate"):
            cmd += ["--emit-span-cert", str(folder / "span-cert.json")]
    return cmd


def admit(elapsed, needed, manifest):
    return elapsed < manifest["admit_until_seconds"] and elapsed + needed <= manifest["kill_at_seconds"]


def pair_budget(geometry, baseline):
    # Reserve actual observation-derived campaign allowance plus both check caps.
    return min(2 * baseline + 60, 2 * geometry["profile_cap"]), 240


def known_test_failure(k, name, process, stderr, stdout, manifest):
    expected = (f"ERROR: boundary band is not BZ-clean or exact BZ check is unsupported for K={k}. Use "
                "--allow-uncertified-boundary-band only for non-accepted diagnostics.")
    return (k != 36 and name in manifest["known_nonsquare_test_failures"] and process.get("returncode") == 3
            and not process.get("timed_out") and stderr.strip() == expected and not stdout.strip())


def test_outcome(name, process, cwd, known, stdout, stderr):
    """Record execution separately from coverage; rc=0 never proves GPU parity.

    The four scopes below were checked against the current test source. In
    particular, face_groups executes real GPU face-debug fixtures even though
    its additional whole-TileOp comparison prints a CPU-only pending message.
    Missing or unfamiliar markers remain UNASSESSED, never full GPU coverage.
    This metadata does not participate in the execution or scientific gates.
    """
    pending = [line.strip() for line in (stdout + "\n" + stderr).splitlines()
               if "pending gpu" in line.lower()]
    reviewed = {
        "test_full_tileop_parity": ("pending GPU: full 256 B parity compared CPU oracle only", "CPU_ONLY"),
        "test_face_groups_parity": ("pending GPU: K5 face group parity compared CPU oracle only", "PARTIAL_GPU"),
        "test_k3k4_parent_parity": ("test_k3k4_parent_parity: pending GPU K3/K4 test API. Expected symbols:", "CPU_ONLY"),
        "test_dense_remap_adversarial": ("test_dense_remap_adversarial: pending GPU K3/K4 test API. Expected symbols:", "CPU_ONLY"),
    }
    marker, scope = reviewed.get(name, (None, "UNASSESSED"))
    completed = process.get("returncode") == 0 and not process.get("timed_out")
    return {"name": name, "returncode": process["returncode"], "cwd": str(cwd),
            "known_nonsquare_BZ_failure": known,
            "execution_status": "EXPECTED_REJECTION" if known else "COMPLETED" if completed else "FAILED",
            "coverage_status": "INCOMPLETE_GPU_PARITY" if pending else "UNASSESSED",
            "gpu_scope": scope if completed and pending == [marker] else "UNASSESSED",
            "pending_gpu_messages": pending}


def quota_exception(row, record, stderr, stdout, manifest):
    return (row_id(row) == "k26-span/audit" and (row["k_sq"], row["r_inner"], row["r_outer"]) == (26, 1015639, 1038321)
            and row["sample_seed"] == 17334610884164471674 and record.get("returncode") == 1
            and not record.get("timed_out") and stderr.strip() == manifest["known_k26_quota_stderr"] and not stdout.strip())


def ctest_working_directory(test, build):
    """Honor CTest's directory contract, restricted to this K's fresh build."""
    build = Path(build).resolve(strict=True)
    base.require(build.is_dir(), "CTest build directory missing")
    properties = test.get("properties", [])
    base.require(isinstance(properties, list) and all(isinstance(p, dict) for p in properties), "invalid CTest properties")
    values = [p.get("value") for p in properties if p.get("name") == "WORKING_DIRECTORY"]
    base.require(len(values) <= 1, "duplicate CTest WORKING_DIRECTORY")
    # CTest defaults to the current binary directory when no property is set.
    raw = values[0] if values else str(build)
    base.require(isinstance(raw, str) and bool(raw), "missing CTest working directory value")
    path = Path(raw)
    resolved = (path if path.is_absolute() else build / path).resolve(strict=True)
    base.require(resolved.is_dir() and resolved.is_relative_to(build), "unsafe CTest working directory outside this K build")
    return resolved


def validate_profile(profile, row, cmd, sha, manifest, expected_gpu=DEFAULT_GPU):
    shape = {k: row[k] for k in ("k_sq", "r_inner", "r_outer")}
    shape["width"] = row["r_outer"] - row["r_inner"]
    base.require(profile.get("radii") == shape and profile.get("region") == "full-octant", "profile geometry mismatch")
    base.require(profile.get("command") == cmd, "profile command mismatch")
    identity = profile.get("build", {})
    arch = f"sm_{gpu_architecture(expected_gpu)}"
    base.require(identity.get("commit") == sha and identity.get("cuda_arch") == arch
                 and identity.get("identity") == f"campaign_main_cuda:{sha}:{arch}", "profile binary/source mismatch")
    base.require(profile.get("verdict") == row["expected"], "unexpected detector verdict")
    level = "audit" if row["variant"] == "audit" else "profile"
    base.require(profile.get("telemetry_level") == level and isinstance(profile.get("stats_v2"), dict), "telemetry contract mismatch")
    enabled = row["variant"] == "profile-ee"
    base.require(profile.get("early_exit_enabled") is enabled and type(profile.get("early_exit_taken")) is bool, "early-exit mode mismatch")
    tiles = profile.get("tiles", {})
    base.require(all(type(tiles.get(k)) is int and tiles[k] > 0 for k in ("active", "produced", "ingested")), "tile counts missing")
    base.require(tiles["ingested"] <= tiles["produced"] <= tiles["active"], "tile count order invalid")
    if not enabled or not profile["early_exit_taken"]:
        base.require(tiles["active"] == tiles["produced"] == tiles["ingested"], "full ingest missing")
    if profile["early_exit_taken"]:
        base.require(enabled and profile["verdict"] == "SPANNING", "invalid early-exit verdict")
    else:
        base.require(enabled or profile["early_exit_taken"] is False, "unexpected early exit")
    counters = profile.get("overflow_counters", {})
    required = {"k1_cand_overflow_count", "k4_prime_overflow_count", "k4_group_overflow_count", "k5_port_overflow_count"}
    base.require(set(counters) == required and all(type(v) is int and v == 0 for v in counters.values()), "overflow/shape failure")
    base.require(profile.get("host_tileop_counters", {}).get("emitted_overflow_bit_count") == 0, "host overflow/missing counter")
    bz = profile.get("bz", {})
    if row["k_sq"] == 36:
        base.require(bz.get("checked") is True and bz.get("clean") is True and bz.get("override_used") is False, "K36 BZ failure")
    else:
        base.require(bz.get("checked") is False and bz.get("clean") is False and bz.get("override_used") is True, "nonsquare diagnostic BZ provenance changed")


def canonical_check(row, report, process, sample_ok, known_quota=False, profile=None):
    base.require(isinstance(report.get("errors"), list), "checker errors missing")
    if row["variant"] in {"profile-ee", "profile-full"}:
        base.require(isinstance(profile, dict) and profile.get("telemetry_level") == "profile",
                     "sample-free profile evidence missing")
        stats, cmd = profile.get("stats_v2", {}), profile.get("command", [])
        forbidden = {"--tile-sample-count", "--sample-seed", "--sample-manifest", "--tile-sample-out", "--emit-span-cert"}
        base.require(isinstance(cmd, list) and bool(cmd) and all(isinstance(arg, str) for arg in cmd)
                     and not any(arg.split("=", 1)[0] in forbidden for arg in cmd), "profile requested sample/certificate evidence")
        base.require(type(stats.get("tile_samples_written")) is int and stats["tile_samples_written"] == 0
                     and all(stats.get(key) == "" for key in ("sample_manifest_path", "tile_sample_path", "span_cert_path"))
                     and not sample_ok and not known_quota, "profile is not explicitly sample-free")
        expected = PROFILE_PATH_ERRORS | (BZ_ERRORS if row["k_sq"] != 36 else set())
        base.require(process["returncode"] == 1 and not process.get("timed_out") and report.get("status") == "REJECT"
                     and set(report["errors"]) == expected, "unexpected sample-free profile canonical rejection")
        return "REJECT"  # Diagnostic timing only; never upgrade the canonical checker.
    if row["k_sq"] != 36:
        errors = set(report["errors"])
        allowed = BZ_ERRORS | (QUOTA_ERRORS if known_quota else set())
        base.require(process["returncode"] == 1 and report.get("status") == "REJECT" and BZ_ERRORS <= errors
                     and errors <= allowed, "unexpected canonical rejection beyond declared diagnostic BZ")
        return "REJECT"
    if row["variant"] == "audit":
        base.accept_report(report, row["expected"], process)
        base.require(sample_ok, "sample audit missing")
    else:
        base.require(process["returncode"] == 0 and report.get("status") == "RUN_CONTRACT_PASS" and not report["errors"], "profile contract rejected")
    return report["status"]


def pair_compare(early, full):
    for key in ("radii", "region", "build", "verdict", "telemetry_level", "chunk"):
        if key == "chunk":
            base.require(early[key]["target_tiles"] == full[key]["target_tiles"], "pair chunk mismatch")
        else:
            base.require(early.get(key) == full.get(key), f"pair {key} mismatch")
    normalized = lambda p: [arg for arg in p["command"] if arg != "--no-early-exit"]
    ec, fc = normalized(early), normalized(full)
    ec[ec.index("--profile") + 1] = fc[fc.index("--profile") + 1]
    base.require(ec == fc and early["early_exit_enabled"] is True and full["early_exit_enabled"] is False, "pair commands differ")
    base.require(full["tiles"]["active"] == full["tiles"]["ingested"] == full["tiles"]["produced"], "pair full ingest missing")
    et, ft = early["timings_seconds"]["total"], full["timings_seconds"]["total"]
    return {"early_exit_exercised": early["early_exit_taken"], "profile_full_over_early": ft / et if et > 0 else None,
            "early_ingested_fraction": early["tiles"]["ingested"] / early["tiles"]["active"],
            "early_produced_not_ingested": early["tiles"]["produced"] - early["tiles"]["ingested"]}


def cgroup_memory_paths(root=Path("/sys/fs/cgroup"), membership=Path("/proc/self/cgroup")):
    """Observe the current memory group and ancestors, retaining path provenance."""
    groups = {root, root / "memory"}
    try:
        for line in membership.read_text().splitlines():
            _, controllers, relative = line.split(":", 2)
            if controllers == "" or "memory" in controllers.split(","):
                mount = root if controllers == "" else root / "memory"
                # A namespace-relative /../../host path must never escape the mount.
                relative_path = Path(relative.lstrip("/"))
                if ".." in relative_path.parts:
                    continue
                current = mount / relative_path
                while current.is_relative_to(mount):
                    groups.add(current)
                    current = current.parent
    except (OSError, ValueError):
        pass
    return sorted(groups)


def observe_cgroup_memory():
    records = []
    for group in cgroup_memory_paths():
        record = {"path": str(group)}
        for name in ("memory.events", "memory.current", "memory.max", "memory.usage_in_bytes",
                     "memory.limit_in_bytes", "memory.failcnt"):
            try:
                record[name] = (group / name).read_text()[:16384]
            except OSError:
                pass
        if len(record) > 1:
            records.append(record)
    return records


def validate_gpu_identity(output, expected_gpu=DEFAULT_GPU):
    arch = gpu_architecture(expected_gpu)
    rows = [line.split(",") for line in output.splitlines() if line.strip()]
    base.require(len(rows) == 1 and len(rows[0]) == 3, "exactly one GPU identity required")
    name, uuid, memory = (value.strip() for value in rows[0])
    base.require(name == expected_gpu and uuid.startswith("GPU-") and len(uuid) > 4,
                 f"exact {expected_gpu} with UUID required")
    base.require(memory.isdigit() and int(memory) >= 23000, "24GB GPU VRAM required")
    return {"name": name, "uuid": uuid, "memory_mib": int(memory), "cuda_arch": f"sm_{arch}"}


class Observer:
    """One-second host/GPU snapshots; no credentials or full environment dump."""
    def __init__(self, out, stop_at):
        self.out, self.stop_at = out, stop_at
        self.stop = threading.Event()
        self.thread = threading.Thread(target=self.observe, daemon=True)

    def observe(self):
        fields = "timestamp,uuid,utilization.gpu,memory.used,power.draw,temperature.gpu,clocks.sm,clocks.mem"
        optional = ",clocks_throttle_reasons.active"
        with (self.out / "observer.jsonl").open("a", buffering=1) as stream:
            while not self.stop.is_set() and time.monotonic() < self.stop_at:
                tick = time.monotonic()
                record = {"unix": time.time(), "monotonic": tick}
                record["process_groups"] = process_groups()
                record["cgroup_memory"] = observe_cgroup_memory()
                for name, path in (("cpu_stat", "/proc/stat"), ("loadavg", "/proc/loadavg"),
                                   ("memory_events", "/sys/fs/cgroup/memory.events"), ("memory_current", "/sys/fs/cgroup/memory.current")):
                    try:
                        record[name] = Path(path).read_text()[:16384]
                    except OSError:
                        record[name] = None
                try:
                    gpu = subprocess.run(["nvidia-smi", f"--query-gpu={fields}{optional}", "--format=csv,noheader,nounits"],
                                         text=True, capture_output=True, timeout=.8)
                    record["gpu"] = {"fields": fields + optional, "returncode": gpu.returncode, "stdout": gpu.stdout, "stderr": gpu.stderr}
                    if gpu.returncode and optional:
                        record["throttle_unavailable"] = True
                        optional = ""  # Retain common fields on subsequent ticks.
                except (OSError, subprocess.TimeoutExpired) as exc:
                    record["gpu_unavailable"] = str(exc)
                stream.write(json.dumps(record) + "\n")
                self.stop.wait(max(0, 1 - (time.monotonic() - tick)))

    def close(self):
        self.stop.set()
        self.thread.join(timeout=2)


def process_groups():
    records, leaders = [], set()
    for path in Path("/proc").glob("[0-9]*/stat"):
        try:
            fields = path.read_text().rsplit(")", 1)[1].split()
            group = int(fields[2])
            records.append((group, int(fields[21]) * os.sysconf("SC_PAGE_SIZE"), int(fields[11]) + int(fields[12])))
            if int(fields[1]) == os.getpid():
                leaders.add(group)
        except (OSError, IndexError, ValueError):
            continue
    return [{"pgid": group, "rss_bytes": sum(r[1] for r in records if r[0] == group),
             "cpu_seconds": sum(r[2] for r in records if r[0] == group) / os.sysconf("SC_CLK_TCK")}
            for group in sorted(leaders)]


class Experiment:
    def __init__(self, args, manifest):
        overrides = operational_overrides(args)
        manifest = apply_operational_overrides(manifest, overrides)
        self.expected_gpu = getattr(args, "expected_gpu", DEFAULT_GPU)
        self.cuda_arch = gpu_architecture(self.expected_gpu)
        self.optional_build_seconds = overrides.get("optional_build_seconds", 180)
        manifest = {**manifest, "cuda_arch": self.cuda_arch}
        self.args, self.m, self.out = args, manifest, args.out
        self.started = time.monotonic()
        self.kill_at = self.started + manifest["kill_at_seconds"]
        self.build_at = self.started + manifest["build_seconds"]
        self.admit_at = self.started + manifest["admit_until_seconds"]
        self.seal_at = self.started + manifest["seal_by_seconds"]
        self.deadlines = deadline_identity(args)
        if self.deadlines:
            # Convert once: retries inherit UTC deadlines, wall-clock adjustment
            # during a run cannot silently grant more execution time.
            now = time.time()
            base.require(self.deadlines["create_request_unix"] <= now, "Runpod create time is in the future")
            base.require(now < self.deadlines["campaign_deadline_unix"], "campaign deadline already exhausted")
            self.kill_at = self.started + self.deadlines["campaign_deadline_unix"] - now
            self.admit_at = self.kill_at
            self.seal_at = self.started + self.deadlines["seal_deadline_unix"] - now
            self.build_at = min(self.build_at, self.started + self.deadlines["build_deadline_unix"] - now)
            if "repair_build_seconds" in overrides:
                self.build_at = min(self.started + overrides["repair_build_seconds"], self.kill_at)
                self.deadlines["effective_repair_build_deadline_unix"] = now + self.build_at - self.started
        self.env = os.environ.copy()
        self.env.update(PYTHONDONTWRITEBYTECODE="1", CTEST_PARALLEL_LEVEL="1")
        self.rows = [{"id": row_id(r), "required": r["required"], "execution_status": "BLOCKED_DEPENDENCY"} for r in schedule(manifest)]
        self.summary = {"mode": "static-annulus", "rows": self.rows, "pairs": {}, "status": "INCOMPLETE",
                        "expected_gpu": self.expected_gpu, "cuda_arch": f"sm_{self.cuda_arch}"}
        if overrides:
            self.summary["operational_overrides"] = overrides
        self.summary["pair_status"] = {r["id"]: "PAIR_INCOMPLETE" for r in schedule(manifest) if r["variant"] != "audit"}
        self.baselines = {}
        self.built_ks = set()
        # run_process grants TERM five seconds before KILL; contain that grace
        # inside the shared scientific deadline, not after minute 48.
        self.child_deadline = self.kill_at - (5 if self.deadlines else 0)
        if self.deadlines:
            self.summary["deadlines"] = self.deadlines

    def admits(self, needed):
        now = time.monotonic()
        return now < self.admit_at and now + needed <= self.child_deadline

    def event(self, kind, **values):
        self.summary["required_core_complete"] = all(r["execution_status"] == "COMPLETED" for r in self.rows if r["required"])
        with (self.out / "events.jsonl").open("a") as stream:
            stream.write(json.dumps({"event": kind, "unix": time.time(), "elapsed": time.monotonic() - self.started, **values}) + "\n")
        pending = self.out / "result.json.pending"
        base.write(pending, self.summary)
        pending.replace(self.out / "result.json")

    def process(self, cmd, logs, label, seconds, deadline=None, allow=(), cwd=None):
        self.event("child-start", label=label, command=list(map(str, cmd)), cwd=str(Path.cwd() if cwd is None else cwd))
        try:
            result = base.run_process(cmd, logs, label, seconds, min(deadline or self.kill_at, self.child_deadline), self.env, cwd=cwd)
        except base.ReentryError:
            result = pf.load_json(logs / f"{label}.process.json")
            if result.get("returncode") not in allow or result.get("timed_out") or result.get("error") != f"{label}: child exit {result.get('returncode')}":
                raise
        self.event("child-end", label=label, returncode=result["returncode"], seconds=result["elapsed_seconds"])
        return result

    def copy_build_evidence(self, build, label):
        target = self.out / "configuration-evidence" / label
        target.mkdir(parents=True, exist_ok=True)
        for name in ("CMakeCache.txt", "CMakeFiles/CMakeConfigureLog.yaml", "CMakeFiles/CMakeError.log", "CMakeFiles/CMakeOutput.log"):
            if (build / name).is_file():
                shutil.copyfile(build / name, target / name.replace("/", "_"))

    def recovery_drill(self):
        """Bounded non-GPU timeout, group cleanup proof, then a fresh success."""
        logs = self.out / "recovery-drill"
        deadline = min(time.monotonic() + 25, self.build_at, self.child_deadline)
        base.require(deadline - time.monotonic() >= 10, "insufficient time for recovery drill")
        self.event("recovery-drill-start")
        timed_out = False
        try:
            base.run_process([sys.executable, "-c", "import os,time; print(os.getpgrp(), flush=True); time.sleep(60)"],
                             logs, "timeout", 1, deadline, self.env, timed=False)
        except base.ReentryError:
            record = pf.load_json(logs / "timeout.process.json")
            base.require(record.get("timed_out") is True and record.get("returncode") is not None,
                         "recovery drill failed for a reason other than the expected timeout")
            timed_out = True
        base.require(timed_out, "recovery drill unexpectedly completed without timeout")
        pgid = int((logs / "timeout.stdout.log").read_text().strip())
        base.require(pgid > 1, "invalid recovery drill process group")
        try:
            os.killpg(pgid, 0)
        except ProcessLookupError:
            pass
        else:
            raise base.ReentryError("recovery drill process group survived timeout")
        base.run_process([sys.executable, "-c", "print('RECOVERY_SUCCESS')"], logs, "success", 5,
                         deadline, self.env, timed=False)
        base.require((logs / "success.stdout.log").read_text().strip() == "RECOVERY_SUCCESS",
                     "recovery success output missing")
        base.write(logs / "result.json", {"status": "PASS", "timeout_captured": True,
                                         "process_group_gone": pgid, "fresh_success": True})
        self.event("recovery-drill-complete")

    def build(self, ks=None, include_verification=True):
        logs = self.out / "logs"
        if ks is None:
            ks = list(dict.fromkeys(r["k_sq"] for r in schedule(self.m) if r["required"]))
        deadline = self.build_at if include_verification else min(time.monotonic() + self.optional_build_seconds, self.kill_at)
        common = ["-DCMAKE_BUILD_TYPE=Release", f"-DPython3_EXECUTABLE={sys.executable}", "-DUV_EXECUTABLE=UV_EXECUTABLE-NOTFOUND"]
        vb = self.out / "build-verification"
        supplied_json = getattr(self.args, "json_source", None)
        json_source = Path(supplied_json).resolve() if supplied_json else vb / "_deps/nlohmann_json-src"
        if supplied_json:
            base.write(self.out / "json-source.json", verify_json_source(json_source))
        steps = [("verification", ROOT / "verification", vb, [], self.m["verification_targets"])] if include_verification else []
        for k in ks:
            steps.append((f"k{k}", ROOT / base.CUDA, self.out / f"build-k{k}",
                          [f"-DK_SQ={k}", f"-DCMAKE_CUDA_ARCHITECTURES={self.cuda_arch}", f"-DGAUSSIAN_MOAT_GIT_COMMIT={self.args.source_sha}"], self.m["cuda_targets"]))
        for label, source, build, flags, targets in steps:
            if supplied_json or label != "verification":
                flags += [f"-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON={json_source}"]
            try:
                self.process(["cmake", "-S", str(source), "-B", str(build), *common, *flags], logs, f"configure-{label}", 300, deadline)
                if label == "verification":
                    base.write(self.out / "json-source.json", verify_json_source(json_source))
                self.process(["cmake", "--build", str(build), "--parallel", "4", "--target", *targets], logs, f"build-{label}", 900, deadline)
                base.write(self.out / f"executables-{label}.json", {t: base.digest(build / t) for t in targets})
            finally:
                self.copy_build_evidence(build, label)
        if include_verification:
            self.process(["ctest", "--test-dir", str(vb), "--output-on-failure", "--timeout", "60", "-R", self.m["verification_test_regex"]],
                         logs, "verification-tests", 180, deadline)
        for k in ks:
            build = self.out / f"build-k{k}"
            self.process(["ctest", "--test-dir", str(build), "--show-only=json-v1"], logs, f"test-list-k{k}", 10, deadline)
            tests = json.loads((logs / f"test-list-k{k}.stdout.log").read_text())["tests"]
            base.require({t["name"] for t in tests} == set(self.m["cuda_tests"]), "CUDA test inventory changed")
            outcomes = []
            for test in tests:
                name = test["name"]
                working_directory = ctest_working_directory(test, build)
                result = self.process(test["command"], logs, f"k{k}-{name}", 90, deadline, allow=(3,), cwd=working_directory)
                stderr = (logs / f"k{k}-{name}.stderr.log").read_text()
                stdout = (logs / f"k{k}-{name}.stdout.log").read_text()
                known = known_test_failure(k, name, result, stderr, stdout, self.m)
                base.require(result["returncode"] == 0 or known, f"unexpected CUDA test failure: K{k} {name}")
                outcomes.append(test_outcome(name, result, working_directory, known, stdout, stderr))
                base.write(self.out / f"tests-k{k}.json", outcomes)
            # Explicit replacement for the two recorded nonsquare BZ failures.
            if k != 36:
                self.process([str(build / "campaign_main_cuda"), "--k-sq", str(k), "--r-inner", "100", "--r-outer", "500",
                              "--region", "full-octant", "--no-early-exit", "--allow-uncertified-boundary-band", "--timing"],
                             logs, f"diagnostic-smoke-k{k}", 30, deadline)
            self.built_ks.add(k)
        self.event("builds-and-tests-complete")

    def checks(self, row, folder, cmd, profile, state):
        deadline = min(time.monotonic() + self.m["check_seconds"], self.kill_at)
        validate_profile(profile, row, cmd, self.args.source_sha, self.m, self.expected_gpu)
        state["observed_verdict"] = profile["verdict"]
        state["boundary_status"] = "BUILTIN_EXACT_PASS" if row["k_sq"] == 36 else "RUNTIME_OVERRIDE_DIAGNOSTIC"
        vb = self.out / "build-verification"
        # Per-row external boundary observation remains separate from profile.bz.
        bz_command = ([str(vb / "bz_exact_check")] if row["k_sq"] == 36 else
                      [sys.executable, str(ROOT / "tiles-maxxing/cpp-campaign-v2/scripts/bz_check.py")])
        self.process([*bz_command, "--k-sq", str(row["k_sq"]), "--r-inner", str(row["r_inner"]), "--r-outer", str(row["r_outer"])],
                     folder, "boundary", 30, deadline)
        state["boundary_status"] += "; EXTERNAL_PASS" if row["k_sq"] != 36 else "; INDEPENDENT_EXACT_PASS"
        manifest = samples = cert = None
        sample_result = None
        known_quota = False
        state.update(sample_check_status="NOT_REQUESTED", certificate_status="NOT_REQUESTED")
        if row["variant"] == "audit":
            manifest, samples = folder / "samples.manifest.json", folder / "samples.tiles.jsonl"
            metadata = pf.load_json(manifest)
            for k, v in {**profile["radii"], "region": "full-octant", "sample_count": 512, "target_tile_samples": 512, "seed": row["sample_seed"]}.items():
                base.require(metadata.get(k) == v, f"sample manifest {k} mismatch")
            base.require(pf.count_jsonl_samples(samples)[0] == 512, "sample count not 512")
            sample_result = self.process([str(vb / "tile_sample_check"), "--manifest", str(manifest), "--samples", str(samples)],
                                         folder, "tile-sample", 120, deadline, allow=(1,))
            known_quota = quota_exception(row, sample_result, (folder / "tile-sample.stderr.log").read_text(),
                                          (folder / "tile-sample.stdout.log").read_text(), self.m)
            base.require(sample_result["returncode"] == 0 or known_quota, "independent sample rejection")
            state["sample_check_status"] = "REJECT_KNOWN_K26_QUOTA" if known_quota else "PASS"
            state["manifested_regenerated_count"] = 0 if known_quota else 512
            if known_quota:
                self.process([str(vb / "tile_sample_check"), "--samples", str(samples)], folder, "unmanifested-debug", 120, deadline)
                state["unmanifested_debug_status"] = "PASS_DEBUG_ONLY"
                state["unmanifested_regenerated_count"] = 512
            if row.get("certificate"):
                cert = folder / "span-cert.json"
                self.process([str(vb / "span_cert_check"), str(cert)], folder, "span-cert", 120, deadline)
                state["certificate_status"] = "PASS"
        shape = pf.build_row(profile, folder / "profile.json", "audit" if row["variant"] == "audit" else "sweep",
                             "audit" if row["variant"] == "audit" else "profile", bool(cert))
        bundle = pf.build_bundle(folder / "profile.json", profile, shape, None, manifest, samples, cert,
                                 folder / "campaign.stdout.log", sample_result)
        # None above is deliberate: never replace raw override provenance with a BZ-log record.
        base.write(folder / "bundle.json", bundle)
        report_path = folder / "report.json"
        base.require(not report_path.exists(), "stale postflight report")
        result = self.process([str(vb / "postflight_check"), str(folder / "bundle.json"), "--report", str(report_path)],
                              folder, "postflight", 120, deadline, allow=(1,))
        report = pf.load_json(report_path)
        state["canonical_grade"] = report.get("status")
        state["canonical_grade"] = canonical_check(row, report, result, state["sample_check_status"] == "PASS", known_quota, profile)
        state["diagnostic_reason"] = "nonsquare runtime BZ unsupported; override retained" if row["k_sq"] != 36 else None
        if known_quota:
            state["diagnostic_reason"] += "; known manifest quota rejection preserved"
        if row["variant"] in {"profile-ee", "profile-full"}:
            state["diagnostic_reason"] = (state["diagnostic_reason"] or "") + "; sample-free timing metadata rejection preserved; no sample/certificate acceptance"

    def run_row(self, row, cap):
        state = next(s for s in self.rows if s["id"] == row_id(row))
        if time.monotonic() >= self.admit_at or (self.deadlines and not self.admits(cap + self.m["check_seconds"])):
            state.update(execution_status="SKIPPED_BUDGET", reason="GPU start cutoff reached")
            self.event("start-cutoff", id=row_id(row))
            return False
        folder = self.out / "rows" / row_id(row)
        base.fresh(folder)
        state.update(execution_status="RUNNING", expected_verdict=row["expected"], observed_verdict=None,
                     sample_check_status="MISSING", certificate_status="MISSING" if row.get("certificate") and row["variant"] == "audit" else "NOT_REQUESTED",
                     boundary_status="MISSING", canonical_grade=None, diagnostic_reason=None)
        self.event("row-start", id=row_id(row))
        try:
            cmd = command(self.out, row, self.m)
            result = self.process(cmd, folder, "campaign", cap)
            state["external_wall_seconds"] = result["elapsed_seconds"]
            state["peak_group_rss_bytes"] = result["peak_group_rss_bytes"]
            profile = pf.load_json(folder / "profile.json")
            state["observed_verdict"] = profile.get("verdict")
            self.checks(row, folder, cmd, profile, state)
            state["execution_status"] = "COMPLETED"
            if row["variant"] == "audit":
                self.baselines[row["id"]] = result["elapsed_seconds"]
        except BaseException as exc:
            state["execution_status"] = "TIMEOUT" if "timeout" in str(exc).lower() or time.monotonic() >= self.kill_at else "FAILED"
            state["error"] = f"{type(exc).__name__}: {exc}"
            raise
        finally:
            base.write(folder / "row.json", state)
            self.event("row-end", id=row_id(row), status=state["execution_status"])
        return True

    def queue(self):
        rows = schedule(self.m)
        i = 0
        while i < len(rows):
            row = rows[i]
            group = [row] if row["variant"] == "audit" else rows[i:i + 2]
            if self.deadlines and not row["required"] and any(
                    r["required"] and r["execution_status"] != "COMPLETED" for r in self.rows):
                for skipped in group:
                    next(s for s in self.rows if s["id"] == row_id(skipped)).update(
                        execution_status="BLOCKED_DEPENDENCY", reason="required core incomplete")
                self.event("optional-blocked", id=row["id"], reason="required core incomplete")
                i += len(group)
                continue
            if len(group) == 1:
                cap, needed = row["audit_cap"], row["audit_cap"] + self.m["check_seconds"]
            else:
                baseline = self.baselines.get(row["id"])
                if baseline is None:
                    self.event("pair-blocked", id=row["id"], reason="no coherent full-audit baseline")
                    i += 2
                    continue
                campaigns, checks = pair_budget(row, baseline)
                cap, needed = campaigns / 2, campaigns + checks
            needs_build = bool(self.deadlines and row["k_sq"] not in self.built_ks)
            if not self.admits(needed + (self.optional_build_seconds if needs_build else 0)):
                for skipped in group:
                    next(s for s in self.rows if s["id"] == row_id(skipped)).update(execution_status="SKIPPED_BUDGET")
                self.event("admission-skip", id=row["id"], needed_seconds=needed)
                i += len(group)
                continue
            if needs_build:
                self.event("optional-build-admitted", k_sq=row["k_sq"], reserved_seconds=self.optional_build_seconds + needed)
                self.build([row["k_sq"]], include_verification=False)
                # Measured build duration can consume a reservation. Recheck,
                # never launch a campaign solely on an earlier admission.
                if not self.admits(needed):
                    for skipped in group:
                        next(s for s in self.rows if s["id"] == row_id(skipped)).update(execution_status="SKIPPED_BUDGET")
                    self.event("admission-skip", id=row["id"], needed_seconds=needed)
                    i += len(group)
                    continue
            self.event("admitted", id=row["id"], count=len(group), reserved_seconds=needed)
            completed = [self.run_row(member, cap) for member in group]
            if len(group) == 2 and all(completed):
                path = self.out / "rows" / row["id"]
                self.summary["pairs"][row["id"]] = pair_compare(pf.load_json(path / "profile-ee/profile.json"), pf.load_json(path / "profile-full/profile.json"))
                self.summary["pair_status"][row["id"]] = "PAIR_COMPLETE"
                self.event("pair-complete", id=row["id"])
            i += len(group)
        self.summary["status"] = "EXECUTION_TARGET_COMPLETE" if all(s["execution_status"] == "COMPLETED" for s in self.rows) else "PARTIAL"
        self.summary["early_exit_exercised"] = any(p["early_exit_exercised"] for p in self.summary["pairs"].values())
        self.summary["paper_acceptance"] = "PER_ROW_ONLY; nonsquare diagnostics and known rejected audits are not canonical acceptance"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("plan", "execute"))
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--source-sha", required=True)
    parser.add_argument("--json-source", type=Path, help="optional clean nlohmann/json v3.11.3 checkout; verified before configure")
    parser.add_argument("--bundle", choices=("vast", "runpod"), default="vast")
    parser.add_argument("--expected-gpu", choices=tuple(GPU_ARCHITECTURES), default=DEFAULT_GPU,
                        help="exact nvidia-smi model required before build; selects the CUDA architecture")
    parser.add_argument("--campaign-deadline-utc", help="Runpod: shared first-create time plus 48 minutes, ISO-8601 UTC")
    parser.add_argument("--seal-deadline-utc", help="Runpod: shared first-create time plus 56 minutes, ISO-8601 UTC")
    parser.add_argument("--repair-build-seconds", type=int, help="Runpod explicit repair only: fresh build allowance 1..300s, bounded by original campaign deadline")
    parser.add_argument("--lower-moat-timeout-seconds", type=int, help="Runpod explicit operational cap 1..900s for selected lower K36 audit; no scientific changes")
    parser.add_argument("--optional-build-seconds", type=int, help="Runpod explicit optional build-and-test allowance 1..300s (default 180), reserved before admission within original campaign deadline")
    args = parser.parse_args(argv)
    base.require(re.fullmatch(r"[a-f0-9]{40}", args.source_sha), "full source SHA required")
    args.out = args.out.resolve()
    manifest = load_runpod_manifest() if args.bundle == "runpod" else load_manifest()
    overrides = operational_overrides(args)
    manifest = apply_operational_overrides(manifest, overrides)
    manifest = {**manifest, "cuda_arch": gpu_architecture(args.expected_gpu)}
    deadlines = deadline_identity(args)
    if args.mode == "plan":
        print(json.dumps({"manifest": manifest, "source_sha": args.source_sha,
                          "bundle": args.bundle, "deadlines": deadlines,
                          "operational_overrides": overrides,
                          "expected_gpu": args.expected_gpu, "cuda_arch": f"sm_{gpu_architecture(args.expected_gpu)}",
                          "initial_build_ks": list(dict.fromkeys(r["k_sq"] for r in schedule(manifest) if r["required"])),
                          "json_source_requested": str(args.json_source.resolve()) if args.json_source else None,
                          "executions": [{**r, "command": command(args.out, r, manifest)} for r in schedule(manifest)]}, indent=2))
        return 0
    base.require(platform.system() == "Linux" and not args.out.is_relative_to(ROOT), "execute requires Linux and output outside source")
    base.require(not args.out.with_name(args.out.name + ".evidence.tar.gz").exists(), "archive already exists")
    experiment = Experiment(args, manifest)
    base.fresh(args.out)
    observer = Observer(args.out, experiment.kill_at)
    old_term = signal.signal(signal.SIGTERM, lambda *_: (_ for _ in ()).throw(KeyboardInterrupt("SIGTERM")))
    try:
        base.write(args.out / "planned-manifest.json", manifest)
        base.write(args.out / "source.json", base.verify_source(ROOT, args.source_sha))
        memory = base.effective_memory()
        base.write(args.out / "memory-before.json", memory)
        base.require(memory["effective_available_bytes"] >= 48 * 2**30, "effective memory below 48GiB")
        base.require(shutil.disk_usage(args.out).free >= 15 * 2**30, "free disk below 15GiB")
        base.write(args.out / "environment.json", {"platform": platform.platform(), "python": sys.version,
                   "cpu_count": os.cpu_count(), "allowed_cpus": sorted(os.sched_getaffinity(0)),
                   "variables": {k: experiment.env.get(k) for k in ("CUDA_VISIBLE_DEVICES", "CC", "CXX", "CUDACXX")}})
        commands = {"nvidia": ["nvidia-smi"], "nvcc": ["nvcc", "--version"], "compiler": ["g++", "--version"], "cmake": ["cmake", "--version"],
                    "mpmath": [sys.executable, "-c", "import mpmath; print(mpmath.__version__); assert mpmath.__version__ == '1.3.0'"],
                    "gpu-processes": ["nvidia-smi", "--query-compute-apps=pid", "--format=csv,noheader"],
                    "gpu-memory": ["nvidia-smi", "--query-gpu=memory.total", "--format=csv,noheader,nounits"]}
        commands["gpu-identity"] = ["nvidia-smi", "--query-gpu=name,uuid,memory.total", "--format=csv,noheader,nounits"]
        for label, cmd in commands.items():
            experiment.process(cmd, args.out / "logs", label, 20, experiment.build_at)
        base.require(not (args.out / "logs/gpu-processes.stdout.log").read_text().strip(), "GPU not isolated")
        gpus = (args.out / "logs/gpu-memory.stdout.log").read_text().splitlines()
        base.require(len(gpus) == 1 and int(gpus[0]) >= 23000, "one GPU with at least 23000MiB VRAM required")
        base.write(args.out / "gpu-identity.json", validate_gpu_identity(
            (args.out / "logs/gpu-identity.stdout.log").read_text(), args.expected_gpu))
        observer.thread.start()
        if args.bundle == "runpod":
            experiment.recovery_drill()
        experiment.build()
        experiment.queue()
        return 0 if experiment.summary["status"] == "EXECUTION_TARGET_COMPLETE" else 1
    except BaseException as exc:
        experiment.summary.update(status="PARTIAL_FAILED", error=f"{type(exc).__name__}: {exc}")
        print(experiment.summary["error"], file=sys.stderr)
        return 1
    finally:
        if observer.thread.is_alive():
            observer.close()
        experiment.event("sealing", elapsed_seconds=time.monotonic() - experiment.started)
        try:
            remaining = experiment.seal_at - time.monotonic()
            base.require(remaining > 0, "sealing deadline already exhausted")
            def seal_timeout(*_):
                raise TimeoutError("sealing deadline; preserve raw closed evidence")
            old_alarm = signal.signal(signal.SIGALRM, seal_timeout)
            signal.setitimer(signal.ITIMER_REAL, remaining)
            try:
                print(f"Evidence: {base.collect(args.out)}")
            except (TimeoutError, OSError) as exc:
                experiment.summary.update(seal_status="FAILED", seal_error=str(exc))
                base.write(args.out / "result.json", experiment.summary)
                raise
            finally:
                signal.setitimer(signal.ITIMER_REAL, 0)
                signal.signal(signal.SIGALRM, old_alarm)
        finally:
            signal.signal(signal.SIGTERM, old_term)


if __name__ == "__main__":
    raise SystemExit(main())
