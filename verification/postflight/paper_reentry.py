#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["mpmath==1.3.0"]
# ///
"""Frozen December 17 paper reruns. No provider actions or budget extensions.

Use plan before execute with the same arguments. Both deadlines must be UTC.
The provider guard owns rental shutdown. An audit checks 512 production tiles
per row. A positive row additionally requires an independently checked path.
"""
from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import signal
import sys
import tarfile
import time

sys.dont_write_bytecode = True
import broad_reentry as broad  # noqa: E402
import k36_reentry as base  # noqa: E402
import postflight_orchestrate as pf  # noqa: E402

ROOT = base.ROOT
require = base.require
WALL = {"k36": 3600, "k40": 16 * 3600, "probe36": 7200, "replay32": 90 * 60}
EXACT = "--exact-integer-bz"
OVERRIDE = "--allow-uncertified-boundary-band"
IF_SPANNING = "--emit-span-cert-if-spanning"
SPECS = (
    ("k36-span", 36, 80000000, 80015782, "SPANNING"),
    ("k36-moat", 36, 80000000, 80015790, "MOAT"),
    ("k36-lower-moat", 36, 72739560, 72772328, "MOAT"),
    ("k40-moat", 40, 855000001, 855262145, "MOAT"),
)
# New measurements have no predicted verdict. Keep the two established
# calibration endpoints and the larger, memory-intensive shell opt-in.
PROBES = (
    *((f"cal36-w{w}", 36, 80000000, 80000000 + w, None) for w in range(15782, 15791)),
    ("edge36-w32768", 36, 66869528, 66902296, None),
    ("edge36-w65536", 36, 66869528, 66935064, None),
)
OPT_IN = {"cal36-w15782", "cal36-w15790", "edge36-w65536"}
# A fixed static-annulus workload. Each scan has a separate audit sample.
REPLAY32 = tuple((f"replay32-{label}", 32, 101, 2823061, "MOAT")
                 for label in ("warmup", "run1", "run2", "run3"))
REPLAY32_GRID = "6ca3749164b077322d7523746b4566085d7844e2471ca4d9964382a398e28a65"


def manifest(bundle, only=()):
    inherited = broad.load_manifest()
    m = {key: inherited[key] for key in (
        "schema_version", "mode", "build_seconds", "chunk_size", "check_seconds", "rss_gib",
        "cuda_targets", "cuda_tests", "verification_targets", "verification_test_regex")}
    m.update(bundle=bundle, kill_at_seconds=WALL[bundle], known_nonsquare_test_failures=[],
             seed_domain="tileop-paper-20261217", geometries=[])
    m["verification_test_regex"] = m["verification_test_regex"].replace(
        "boundary_semantics_test|", "boundary_semantics_test|boundary_semantics_assertion_contract|")
    if bundle in ("k36", "probe36"):
        m["cuda_targets"].append("cuda_tile_capture")
    requested = [name.removesuffix("/audit") for name in only]
    probe = bundle == "probe36"
    if bundle == "replay32":
        require(not requested, "replay32 requires the warmup and all three timed scans")
        specs = REPLAY32
    elif probe:
        specs = PROBES
    else:
        specs = [spec for spec in SPECS if bundle == f"k{spec[1]}"]
    if probe or bundle == "replay32":
        m["seed_domain"] += "-" + bundle
    for name, k, ri, ro, verdict in specs:
        if requested and name not in requested:
            continue
        if probe and not requested and name in OPT_IN:
            continue
        key = f"{m['seed_domain']}:{name}:{k}:{ri}:{ro}".encode()
        seed = int.from_bytes(hashlib.sha256(key).digest()[:8], "big")
        row = dict(id=name, k_sq=k, r_inner=ri, r_outer=ro, expected=verdict,
                   variant="audit", required=True, certificate=verdict == "SPANNING",
                   sample_seed=seed, audit_cap=WALL[bundle])
        if probe:
            row.update(certificate=None, certificate_policy="if-spanning")
            if name == "edge36-w65536" and "edge36-w32768" in requested:
                row.update(required=False, after_spanning="edge36-w32768")
        m["geometries"].append(row)
    require(m["geometries"] and (not requested or len(m["geometries"]) == len(requested)),
            "missing, duplicate or wrong-bundle --only row")
    return m


def command(out, row, m):
    # Share the audited sample and certificate arguments. The historical
    # nonsquare diagnostic switch must never reach a paper campaign.
    cmd = broad.command(out, row, m)
    if m["bundle"] == "probe36":
        cmd += [IF_SPANNING, str(out / "rows" / broad.row_id(row) / "span-cert.json")]
    return [item for item in cmd if item != OVERRIDE] + [EXACT]


def detector_command(cmd):
    """Use the same complete scan and audit, without retaining a witness forest."""
    require(cmd.count(IF_SPANNING) == 1 and cmd[-3] == IF_SPANNING and
            cmd[-1] == EXACT and "--emit-span-cert" not in cmd and "--trace-spanning-path" not in cmd,
            "expected a conditional certificate command")
    return [*cmd[:-3], EXACT]


def capture_commands(out, sha):
    return [[str(out / "build-k36/cuda_tile_capture")],
            [sys.executable, str(ROOT / base.CUDA / "scripts/check_tile_capture.py"),
             str(out / "capture/tiles.stdout.log"), "--commit", sha]]


def plan(args):
    m = manifest(args.bundle, args.only)
    m["cuda_arch"] = broad.gpu_architecture(args.expected_gpu)
    campaign = broad.parse_utc(args.campaign_deadline_utc)
    seal = broad.parse_utc(args.seal_deadline_utc)
    require(campaign < seal, "seal deadline must follow campaign deadline")
    runs = [{**row, "row_id": broad.row_id(row), "command": command(args.out, row, m)}
            for row in m["geometries"]]
    if getattr(args, "defer_trace", False):
        require(args.bundle == "probe36", "--defer-trace is only for open probes")
        for run in runs:
            run["detector_command"] = detector_command(run["command"])
    return {"manifest": m, "source_sha": args.source_sha, "bundle": args.bundle,
            "expected_gpu": args.expected_gpu, "cuda_arch": "sm_" + m["cuda_arch"],
            "json_source_requested": str(args.json_source), "initial_build_ks": [m["geometries"][0]["k_sq"]],
            "deadlines": {"campaign_deadline_unix": campaign, "seal_deadline_unix": seal},
            "capture_commands": capture_commands(args.out, args.source_sha)
            if args.bundle in ("k36", "probe36") else [],
            "executions": runs}


def replay32_bands(ri, ro):
    """Bisect the integer norms directly, independently of campaign radical rounding."""
    require((ri, ro) == (101, 2823061), "unsupported K32 geometry")

    def compare(n, x):
        # Sign of n - (sqrt(x) + sqrt(32))². Check the sign before squaring.
        d = n - x - 32
        return -1 if d < 0 else d*d - 128*x

    def first(predicate):
        lo, hi = -1, 4 * ro**2
        while hi - lo > 1:
            mid = (lo + hi) // 2
            if predicate(mid):
                hi = mid
            else:
                lo = mid
        return hi

    endpoint = 7969636944389
    require(compare((ro - 1)**2, endpoint) <= 0 < compare(ro**2, endpoint), "K32 radius bracket")
    # Inner band is open on the left. Outer band is closed on the left.
    i, j = (first(lambda n: compare(n, x) > 0) for x in (ri**2 - 1, ri**2))
    u, v = (first(lambda n: compare(x, n) <= 0) for x in (ro**2, ro**2 + 1))
    # A Gaussian-prime norm is 2 or 1 modulo 4.
    require(j == i + 1 and v == u + 1 and i % 4 == 3 and u % 4 == 0, "K32 boundary exclusion")
    return [i], [u]


def census_architecture(k, expected_gpu):
    # The K34 measurement can also be built with the Blackwell image.
    # Keep the allowlist of the frozen campaign bundles unchanged.
    if k == 34 and expected_gpu == "NVIDIA GeForce RTX 5090":
        return "120"
    return broad.gpu_architecture(expected_gpu)


def expected_bz(row):
    # At K=36 the inner upper endpoint is integral and the open lower
    # endpoint is between one and two units below it. The outer lower
    # endpoint is integral and its interval has width below one.
    k, ri, ro = (row[name] for name in ("k_sq", "r_inner", "r_outer"))
    if k == 32:
        inner, outer = replay32_bands(ri, ro)
    elif k == 34:
        require((ri, ro) == (101, 24289458), "unsupported K34 geometry")
        # Bracket both ends of each radical. Inner is open on the left,
        # outer on the right. An even norm above 2 cannot be prime here.
        from math import isqrt
        a, b = ri**2, ro**2
        p, q = isqrt(136*a), isqrt(136*b)
        require(p*p < 136*(a-1) < (p+1)**2 and
                q*q < 136*(b+1) < (q+1)**2, "K34 boundary brackets")
        inner, outer = [a+k+p], [b+k-q]
        require(inner == [11412] and outer == [589977486672476], "K34 boundary exclusion")
    elif k == 36:
        end = (ri + 6) ** 2
        inner, outer = [end - 1, end], [(ro - 6) ** 2]
    else:
        # Independent certificate for this shell only. Each squared radical
        # is bracketed at both ends by consecutive integer squares.
        require((k, ri, ro) == (40, 855000001, 855262145), "unsupported nonsquare shell")
        a, b = ri**2, ro**2
        p, q = 10814989610, 10818305498
        require(p*p <= 160*(a-1) <= 160*a < (p+1)**2 and
                q*q <= 160*b <= 160*(b+1) < (q+1)**2, "boundary bracket failed")
        inner, outer = [a + k + p], [b + k - q]
        require(all(n % 4 == 3 for n in inner + outer), "mod 4 exclusion failed")
    result = dict(method="exact-integer-bz", checked=True, clean=True, override_used=False,
                  bz_i_candidates=inner, bz_o_candidates=outer, bad_norm_count=0,
                  bz_i_candidate_count=len(inner), bz_o_candidate_count=len(outer))
    if k == 36:
        result["sqrt_k"] = 6
    return result


def fields(actual, expected, context):
    # JSON booleans, integers and floats must not compare interchangeably.
    require(isinstance(actual, dict), f"{context} missing")
    for key, value in expected.items():
        require(key in actual and json.dumps(actual[key], sort_keys=True) == json.dumps(value, sort_keys=True),
                f"{context}.{key} mismatch")


def geometry(row):
    return dict(k_sq=row["k_sq"], r_inner=row["r_inner"], r_outer=row["r_outer"],
                width=row["r_outer"] - row["r_inner"])


def validate_profile(profile, row, cmd, args, folder, *, first_pass=False):
    shape = geometry(row)
    arch = "sm_" + census_architecture(row["k_sq"], args.expected_gpu)
    require(cmd.count(EXACT) == 1 and OVERRIDE not in cmd, "uncertified command")
    verdict = row["expected"]
    detector = False
    if args.bundle == "replay32":
        require(verdict == "MOAT" and profile.get("verdict") != "SPANNING",
                "unexpected K32 crossing, inspect this scan before continuing")
    if args.bundle == "probe36":
        require(verdict is None and row["certificate"] is None and row["certificate_policy"] == "if-spanning",
                "probe verdict must be open before execution")
        trace = row["command"]
        require(trace.count(IF_SPANNING) == 1 and "--emit-span-cert" not in trace
                and trace[-3:] == [IF_SPANNING, str(folder / "span-cert.json"), EXACT],
                "conditional certificate command mismatch")
        verdict = profile.get("verdict")
        if "detector_command" in row:
            require(row["detector_command"] == detector_command(trace), "altered detector arguments")
            detector = cmd == row["detector_command"]
            require(detector or (cmd == trace and verdict == "SPANNING"), "wrong deferred trace command")
            require(not detector or first_pass or verdict == "MOAT", "detector alone cannot certify a path")
        else:
            require(cmd == trace, "missing conditional certificate command")
    require(not first_pass or detector, "first pass must use the detector")
    require(verdict in ("MOAT", "SPANNING"), "missing or invalid verdict")
    fields(profile, dict(radii=shape, region="full-octant", command=cmd, verdict=verdict,
                         telemetry_level="audit", early_exit_enabled=False, early_exit_taken=False,
                         bz=expected_bz(row), overflow_counters={key: 0 for key in (
                             "k1_cand_overflow_count", "k4_prime_overflow_count",
                             "k4_group_overflow_count", "k5_port_overflow_count")}), "profile")
    fields(profile.get("build"), dict(commit=args.source_sha, cuda_arch=arch,
           identity=f"campaign_main_cuda:{args.source_sha}:{arch}"), "build")
    fields(profile.get("device"), dict(name=args.expected_gpu), "device")
    fields(profile.get("host_tileop_counters"), dict(emitted_overflow_bit_count=0), "host")
    tiles = profile["tiles"]
    active = tiles["active"]
    require(type(active) is int and active > 0, "no active tiles")
    fields(tiles, dict(produced=active, ingested=active), "tiles")
    if args.bundle == "replay32":
        fields(tiles, dict(active=47772405, columns_ingested=7798), "K32 grid")
        fields(profile.get("hashes"), dict(grid_hash_schema="tower_table_v1", grid=REPLAY32_GRID,
                                           grid_hash=REPLAY32_GRID), "K32 grid")
        fields(profile.get("stats_v2"), dict(geo_i_tiles=1), "K32 inner population")
        elapsed = profile.get("timings_seconds", {}).get("total")
        require(type(elapsed) in (int, float) and 0 < elapsed <= WALL["replay32"], "invalid K32 timer")
    if args.bundle == "source34":
        require(row["k_sq"] == 34 and verdict == "MOAT", "unexpected K34 verdict")
        fields(tiles, dict(active=3535361206, columns_ingested=67091), "K34 grid")
        grid = "ab2b50d3b0091d6dca4ef5c45f73bf080ccee7f1f9037b04919d42e4d4d0a458"
        fields(profile.get("hashes"), dict(grid_hash_schema="tower_table_v1", grid=grid,
                                           grid_hash=grid), "K34 grid")
        fields(profile.get("stats_v2"), dict(geo_i_tiles=1), "K34 inner population")
        elapsed = profile.get("timings_seconds", {}).get("total")
        require(type(elapsed) in (int, float) and 0 < elapsed < 24*3600, "invalid K34 timer")
    paths = dict(sample_manifest_path=str(folder / "samples.manifest.json"),
                 tile_sample_path=str(folder / "samples.tiles.jsonl"),
                 span_cert_path=str(folder / "span-cert.json") if verdict == "SPANNING" and not detector else "")
    fields(profile.get("artifacts"), paths, "artifacts")
    fields(profile.get("stats_v2"), dict(**paths, telemetry_level="audit", sample_seed=row["sample_seed"],
           sample_target_count=512, tile_samples_written=512), "stats_v2")
    return verdict


def probe_certificate(folder, row, verdict):
    """Bind the submitted path to this shell before running the independent checker."""
    cert = folder / "span-cert.json"
    require(not cert.is_symlink(), "unexpected certificate symlink")
    if verdict == "MOAT":
        require(not cert.exists(), "unexpected certificate for MOAT")
        return None
    require(verdict == "SPANNING" and cert.is_file(), "missing crossing certificate")
    payload = pf.load_json(cert)
    fields(payload, dict(schema_version=1, k_sq=row["k_sq"], r_inner=row["r_inner"],
                         r_outer=row["r_outer"], region="full-octant"), "certificate")
    require(isinstance(payload.get("path"), list) and len(payload["path"]) > 0, "empty crossing certificate")
    return len(payload["path"])


def validate_samples(row, metadata, samples):
    shape = geometry(row)
    identity = dict(**shape, region="full-octant", schema_version=2, telemetry_level="audit",
                    claim_id=f"k{shape['k_sq']}-r{shape['r_inner']}-w{shape['width']}")
    sampling = dict(seed=row["sample_seed"], target_count=512, rank_algorithm="tile-rank-v2")
    fields(metadata, dict(**identity, seed=row["sample_seed"], sample_count=512,
                          target_tile_samples=512), "manifest")
    fields(metadata.get("sample_plan"), dict(**sampling, emitted_count=512), "manifest.sample_plan")
    fields(metadata.get("artifacts"), dict(tile_sample_path=str(samples)), "manifest.artifacts")
    if row["k_sq"] in (32, 34):
        # Every inner collar site lies below 107 in both coordinates. The
        # axis prime (0,103) witnesses the sole eligible tile. Keep all 512.
        fields(metadata.get("population_exhaustion", {}).get("geo_I"),
               dict(population=1, population_exhausted=True), "disk inner exhaustion")
        fields(metadata.get("class_counts"), dict(geo_I=1, geo_O=85, axis=85, diagonal=85,
               high_pressure=85, deterministic_random=171), "disk sample allocation")
    seen = set()
    with samples.open() as stream:
        for i, line in enumerate(stream, 1):
            sample = json.loads(line)
            fields(sample, identity, f"sample {i}")
            fields(sample.get("sample_plan"), sampling, f"sample {i}.sample_plan")
            tile = sample["tile"]
            key = (tile["i"], tile["j"])
            require(all(type(x) is int for x in key) and key not in seen, "duplicate or invalid tile")
            if row["k_sq"] in (32, 34):
                require((sample.get("sample_class") == "geo_I") == (key == (0, 0)), "disk inner sample")
            seen.add(key)
    require(len(seen) == 512, "512 distinct samples required")
    if row["k_sq"] in (32, 34):
        require((0, 0) in seen, "missing disk inner sample")


def validate_boundary(text, row):
    record = expected_bz(row)
    lines = text.splitlines()
    require(lines and lines[-1] == "PASS: no Gaussian-prime norms found in BZ_I union BZ_O",
            "external boundary check failed")
    for side in ("I", "O"):
        norms = record[f"bz_{side.lower()}_candidates"]
        expected = f"BZ_{side}: candidate_count={len(norms)} candidates={norms}"
        matches = [line for line in lines if line.startswith(f"BZ_{side}: candidate_count=")]
        require([line.replace(", ", ",") for line in matches] == [expected.replace(", ", ",")],
                "external candidate mismatch")
    return record


class PaperExperiment(broad.Experiment):
    """Reuse the process-group guard, event snapshots, build and CTest inventory."""

    def __init__(self, args, planned):
        # Convert the shared UTC deadlines once. A later clock change cannot
        # stretch a campaign. Preserve the process group's five-second TERM grace.
        self.started, now = time.monotonic(), time.time()
        self.args, self.out, self.plan = args, args.out, planned
        self.m, self.deadlines = planned["manifest"], planned["deadlines"]
        self.expected_gpu, self.cuda_arch = args.expected_gpu, self.m["cuda_arch"]
        remaining = self.deadlines["campaign_deadline_unix"] - now
        require(0 < remaining <= WALL[args.bundle], "campaign deadline expired or exceeds bundle wall")
        self.kill_at = self.started + remaining
        self.child_deadline = self.kill_at - 5
        self.seal_at = self.started + (self.deadlines["seal_deadline_unix"] - now)
        self.build_at = min(self.child_deadline, self.started + self.m["build_seconds"])
        self.env = dict(os.environ, PYTHONDONTWRITEBYTECODE="1", CTEST_PARALLEL_LEVEL="1")
        self.built_ks = set()
        self.rows = [dict(id=row["row_id"], required=row["required"], execution_status="BLOCKED_DEPENDENCY")
                     for row in planned["executions"]]
        self.summary = dict(mode="static-annulus", bundle=args.bundle, rows=self.rows, status="INCOMPLETE",
                            source_sha=args.source_sha, deadlines=self.deadlines, expected_gpu=self.expected_gpu,
                            cuda_arch=planned["cuda_arch"], paper_acceptance="PER_ROW_ONLY")

    def process(self, cmd, logs, label, seconds, deadline=None, allow=(), cwd=None):
        # The old build harness also launches two CTest smoke cases and a
        # nonsquare diagnostic. Execute all three as strict integer checks.
        if Path(cmd[0]).name == "campaign_main_cuda":
            if label in ("diagnostic-smoke-k32", "diagnostic-smoke-k40"):
                cmd = [x for x in cmd if x != OVERRIDE]
                label = label.replace("diagnostic-", "exact-")
            if label != "campaign":
                cmd = [*cmd, EXACT]
                if "--snapshot-out" in cmd:
                    cmd[cmd.index("--snapshot-out") + 1] = str(self.out / "smoke.snapshot.bin")
            require(OVERRIDE not in cmd and cmd.count(EXACT) == 1, "uncertified campaign")
        # No nonzero exits are admissible here, including historical exceptions.
        return super().process(cmd, logs, label, seconds, deadline, allow=(), cwd=cwd)

    def preflight(self):
        base.write(self.out / "source.json", base.verify_source(ROOT, self.args.source_sha))
        memory = base.effective_memory()
        base.write(self.out / "memory-before.json", memory)
        require(memory["effective_available_bytes"] >= 48 * 2**30, "effective memory below 48GiB")
        require(shutil.disk_usage(self.out).free >= 15 * 2**30, "free disk below 15GiB")
        base.write(self.out / "environment.json", dict(platform=platform.platform(), python=sys.version,
                   cpu_count=os.cpu_count(), allowed_cpus=sorted(os.sched_getaffinity(0)),
                   variables={key: self.env.get(key) for key in ("CUDA_VISIBLE_DEVICES", "CC", "CXX", "CUDACXX")}))
        logs = self.out / "logs"
        commands = {"nvidia": ["nvidia-smi"], "nvcc": ["nvcc", "--version"], "compiler": ["g++", "--version"],
                    "cmake": ["cmake", "--version"],
                    "mpmath": [sys.executable, "-c", "import mpmath; print(mpmath.__version__)"],
                    "gpu-processes": ["nvidia-smi", "--query-compute-apps=pid", "--format=csv,noheader"],
                    "gpu-identity": ["nvidia-smi", "--query-gpu=name,uuid,memory.total", "--format=csv,noheader,nounits"]}
        for label, cmd in commands.items():
            self.process(cmd, logs, label, 20, self.build_at)
        require((logs / "mpmath.stdout.log").read_text().strip() == "1.3.0", "mpmath 1.3.0 required")
        require(not (logs / "gpu-processes.stdout.log").read_text().strip(), "GPU not isolated")
        gpu = broad.validate_gpu_identity((logs / "gpu-identity.stdout.log").read_text(), self.expected_gpu)
        base.write(self.out / "gpu-identity.json", gpu)

    def capture(self):
        folder = self.out / "capture"
        base.fresh(folder)
        for label, cmd in zip(("tiles", "comparison"), self.plan["capture_commands"]):
            self.process(cmd, folder, label, 90)
        report = pf.load_json(folder / "comparison.stdout.log")
        fields(report, dict(status="DIAGNOSTIC_TILE_COMPARISON_PASS", device=self.expected_gpu,
               cuda_arch=self.cuda_arch, commit=self.args.source_sha,
               capture_sha256=base.digest(folder / "tiles.stdout.log")), "capture")
        require(len(report["tiles"]) == 7, "seven tile observations required")
        self.summary["tile_capture"] = report["status"]
        self.event("capture-complete", sha256=report["capture_sha256"])

    def checks(self, row, folder, cmd, profile, state):
        deadline = min(self.child_deadline, time.monotonic() + self.m["check_seconds"])
        verdict = validate_profile(profile, row, cmd, self.args, folder)
        probe = self.args.bundle == "probe36"
        if probe:
            state.update(certificate_status="MISSING" if verdict == "SPANNING" else "NOT_APPLICABLE")
            points = probe_certificate(folder, row, verdict)
            if points:
                certificate_hash = base.digest(folder / "span-cert.json")
        vb = self.out / "build-verification"
        checker = ([str(vb / "bz_exact_check")] if row["k_sq"] == 36 else
                   [sys.executable, str(ROOT / "tiles-maxxing/cpp-campaign-v2/scripts/bz_check.py")])
        self.process([*checker, "--k-sq", str(row["k_sq"]), "--r-inner", str(row["r_inner"]),
                      "--r-outer", str(row["r_outer"])], folder, "boundary", 30, deadline)
        boundary = validate_boundary((folder / "boundary.stdout.log").read_text(), row)
        base.write(folder / "boundary.json", {**geometry(row), **boundary})
        state.update(boundary_status="BUILTIN_AND_INDEPENDENT_PASS", bz=boundary)

        metadata, samples = folder / "samples.manifest.json", folder / "samples.tiles.jsonl"
        validate_samples(row, pf.load_json(metadata), samples)
        sample_result = self.process([str(vb / "tile_sample_check"), "--manifest", str(metadata),
                                      "--samples", str(samples)], folder, "tile-sample", 120, deadline)
        require((folder / "tile-sample.stdout.log").read_text().strip() ==
                "tile sample check PASS: checked=512 manifest=checked", "manifested sample check missing")
        state.update(sample_check_status="PASS", manifested_regenerated_count=512)
        cert = None
        if verdict == "SPANNING":
            cert = folder / "span-cert.json"
            self.process([str(vb / "span_cert_check"), str(cert)], folder, "span-cert", 120, deadline)
            proof = (folder / "span-cert.stdout.log").read_text().strip()
            require(re.fullmatch(r"span certificate PASS: points=[1-9]\d*", proof), "certificate proof missing")
            if probe:
                require(proof == f"span certificate PASS: points={points}", "certificate length mismatch")
                require(base.digest(cert) == certificate_hash, "certificate changed during verification")
                state.update(certificate_points=points, certificate_sha256=certificate_hash)
            state.update(certificate_status="PASS")

        profile_path = folder / "profile.json"
        shape = pf.build_row(profile, profile_path, "audit", "audit", bool(cert))
        # Always preserve the embedded BZ record. External checks are additional
        # evidence, never a replacement for the original campaign provenance.
        bundle = pf.build_bundle(profile_path, profile, shape, None, metadata, samples, cert,
                                 folder / "campaign.stdout.log", sample_result)
        if probe:
            recorded = [a["sha256"] for a in bundle["artifacts"] if a["name"] == "span_certificate"]
            require(recorded == ([certificate_hash] if cert else []), "certificate artifact mismatch")
        base.write(folder / "bundle.json", bundle)
        report_path = folder / "report.json"
        require(not report_path.exists(), "stale postflight report")
        child = self.process([str(vb / "postflight_check"), str(folder / "bundle.json"),
                              "--report", str(report_path)], folder, "postflight", 120, deadline)
        report = pf.load_json(report_path)
        fields(report, dict(errors=[]), "postflight")
        base.accept_report(report, verdict, child)
        state.update(canonical_grade=report["status"])

    def queue(self):
        accepted = {}
        negative_inner_radii = set()
        for row, state in zip(self.plan["executions"], self.rows, strict=True):
            folder = self.out / "rows" / row["row_id"]
            base.fresh(folder)
            if "after_spanning" in row and accepted[row["after_spanning"]] == "MOAT":
                state.update(execution_status="SKIPPED_AFTER_MOAT", canonical_grade=None,
                             after_spanning=row["after_spanning"])
                base.write(folder / "row.json", state)
                self.event("row-skip", id=state["id"], status=state["execution_status"])
                continue
            state.update(execution_status="RUNNING", required=True, expected_verdict=row["expected"], canonical_grade=None,
                         sample_seed=row["sample_seed"], sample_check_status="MISSING", boundary_status="MISSING",
                         certificate_status="MISSING" if row["certificate"] is not False else "NOT_REQUESTED")
            self.event("row-start", id=state["id"])
            try:
                # A nominal wall is an upper bound, never an admission cost.
                stop = self.child_deadline - self.m["check_seconds"]
                cap = min(row["audit_cap"], stop - time.monotonic())
                require(cap > 0, "campaign deadline leaves no time for required checks")
                cmd = row.get("detector_command", row["command"])
                result = self.process(cmd, folder, "campaign", cap, stop)
                profile = pf.load_json(folder / "profile.json")
                if "detector_command" in row:
                    # Only the positive branch needs stored stitch edges. Preserve
                    # the first pass intact and require a matching, checked path.
                    v = validate_profile(profile, row, cmd, self.args, folder, first_pass=True)
                    cert = folder / "span-cert.json"
                    require(not cert.exists() and not cert.is_symlink(), "stale detector certificate")
                    if v == "SPANNING":
                        state["detector"] = dict(external_wall_seconds=result["elapsed_seconds"],
                            peak_group_rss_bytes=result["peak_group_rss_bytes"], observed_verdict=v,
                            profile_sha256=base.digest(folder / "profile.json"))
                        first = folder / "detector"
                        base.fresh(first)
                        for path in list(folder.iterdir()):
                            if path != first:
                                require(path.is_file() and not path.is_symlink(), "unexpected detector artifact")
                                path.rename(first / path.name)
                        self.event("replay-for-certificate", id=row["id"])
                        cmd = row["command"]
                        cap = min(row["audit_cap"], stop - time.monotonic())
                        require(cap > 0, "no time for certificate replay")
                        result = self.process(cmd, folder, "campaign", cap, stop)
                        profile = pf.load_json(folder / "profile.json")
                        require(profile.get("verdict") == v, "detector and certificate replay disagree")
                        for name in ("samples.manifest.json", "samples.tiles.jsonl"):
                            require(base.digest(first / name) == base.digest(folder / name),
                                    "detector and replay samples differ")
                state.update(external_wall_seconds=result["elapsed_seconds"], observed_verdict=profile.get("verdict"),
                             peak_group_rss_bytes=result["peak_group_rss_bytes"])
                self.checks(row, folder, cmd, profile, state)
                require(time.monotonic() < self.kill_at, "campaign deadline exceeded")
                if self.args.bundle == "probe36":
                    # The manifest visits each fixed inner radius in ascending width.
                    if state["observed_verdict"] == "MOAT":
                        negative_inner_radii.add(row["r_inner"])
                    else:
                        require(row["r_inner"] not in negative_inner_radii,
                                "crossing after a narrower negative at the same inner radius")
                accepted[row["id"]] = state["observed_verdict"]
                state.update(execution_status="COMPLETED")
            except BaseException as exc:
                if self.args.bundle in ("probe36", "replay32"):
                    state.update(canonical_grade=None)
                state.update(execution_status="TIMEOUT" if "timeout" in str(exc).lower() else "FAILED",
                             error=f"{type(exc).__name__}: {exc}")
                raise
            finally:
                base.write(folder / "row.json", state)
                self.event("row-end", id=state["id"], status=state["execution_status"])
        self.summary["status"] = "EXECUTION_TARGET_COMPLETE"


def collect(out):
    """Publish only complete archives, with stable ordering and tar metadata."""
    archive = out.with_name(out.name + ".evidence.tar.gz")
    partial = out.with_name(archive.name + ".partial")
    checksum = out.with_name(archive.name + ".sha256")
    require(not any(p.exists() for p in (archive, partial, checksum)), "stale archive or checksum")
    paths = sorted(p for p in out.rglob("*") if p.is_file()
                   and not p.relative_to(out).parts[0].startswith("build-") and p != out / "SHA256SUMS")
    require(not any(p.is_symlink() for p in paths), "unexpected evidence symlink")
    sums = out / "SHA256SUMS"
    sums.write_text("".join(f"{base.digest(p)}  {p.relative_to(out)}\n" for p in paths))
    with partial.open("xb") as raw, gzip.GzipFile(filename="", fileobj=raw, mode="wb", mtime=0,
                                                 compresslevel=3) as compressed:
        with tarfile.open(mode="w|", fileobj=compressed) as target:
            for path in [*paths, sums]:
                info = tarfile.TarInfo(str(Path(out.name) / path.relative_to(out)))
                info.size = path.stat().st_size
                with path.open("rb") as source:
                    target.addfile(info, source)
    digest = base.digest(partial)
    partial.replace(archive)
    checksum.write_text(f"{digest}  {archive.name}\n")
    return archive


def execute(args, planned):
    require(platform.system() == "Linux", "execute requires Linux")
    require(not args.out.is_relative_to(ROOT) and not args.out.is_relative_to(args.json_source),
            "output must be outside both sources")
    require(not any(args.out.with_name(args.out.name + ".evidence.tar.gz" + suffix).exists()
                    for suffix in ("", ".partial", ".sha256")), "stale archive or checksum")
    experiment = PaperExperiment(args, planned)
    base.fresh(args.out)
    observer = broad.Observer(args.out, experiment.kill_at)

    def interrupted(*_):
        raise KeyboardInterrupt("SIGTERM")

    def timeout(*_):
        raise TimeoutError("absolute deadline reached")

    old_term = signal.signal(signal.SIGTERM, interrupted)
    old_alarm = signal.signal(signal.SIGALRM, timeout)
    try:
        try:
            signal.setitimer(signal.ITIMER_REAL, max(.001, experiment.kill_at - time.monotonic()))
            base.write(args.out / "plan.json", planned)
            base.write(args.out / "planned-manifest.json", experiment.m)
            experiment.event("preflight")
            experiment.preflight()
            observer.thread.start()
            experiment.recovery_drill()
            experiment.build(planned["initial_build_ks"])
            if planned["capture_commands"]:
                experiment.capture()
            experiment.queue()
        except BaseException as exc:
            experiment.summary.update(status="PARTIAL_FAILED", error=f"{type(exc).__name__}: {exc}")
            print(experiment.summary["error"], file=sys.stderr)
        finally:
            signal.setitimer(signal.ITIMER_REAL, 0)
        try:
            remaining = experiment.seal_at - time.monotonic()
            require(remaining > 0, "sealing deadline already exhausted")
            signal.setitimer(signal.ITIMER_REAL, remaining)
            if observer.thread.is_alive():
                observer.close()
                require(not observer.thread.is_alive(), "observer failed to stop")
            experiment.event("sealing")
            print(f"Evidence: {collect(args.out)}")
        except BaseException as exc:
            experiment.summary.update(seal_status="FAILED", seal_error=str(exc))
            base.write(args.out / "result.json", experiment.summary)
            raise
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, old_alarm)
        signal.signal(signal.SIGTERM, old_term)
    return 0 if experiment.summary["status"] == "EXECUTION_TARGET_COMPLETE" else 1


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("mode", choices=("plan", "execute"))
    parser.add_argument("--bundle", required=True, choices=tuple(WALL))
    parser.add_argument("--only", action="append", default=[], metavar="ROW",
                        help="select a named row, e.g. k36-lower-moat. Repeat for multiple rows. "
                             "probe36 accepts cal36-w15782 through cal36-w15790 and edge36-w32768 or "
                             "edge36-w65536. The two calibration endpoints and 65536 require explicit selection. "
                             "When both edge widths are selected, double only after a verified crossing.")
    parser.add_argument("--defer-trace", action="store_true",
                        help="probe36 only. Run the complete detector first, then repeat crossings "
                             "with path tracing and require a certificate and identical samples.")
    parser.add_argument("--expected-gpu", required=True, choices=tuple(broad.GPU_ARCHITECTURES))
    parser.add_argument("--source-sha", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--json-source", type=Path, required=True, help="clean nlohmann/json v3.11.3 checkout")
    parser.add_argument("--campaign-deadline-utc", required=True)
    parser.add_argument("--seal-deadline-utc", required=True)
    args = parser.parse_args(argv)
    require(re.fullmatch("[a-f0-9]{40}", args.source_sha), "full source SHA required")
    args.out, args.json_source = args.out.resolve(), args.json_source.resolve()
    planned = plan(args)
    if args.mode == "plan":
        print(json.dumps(planned, indent=2))
        return 0
    return execute(args, planned)


if __name__ == "__main__":
    raise SystemExit(main())
