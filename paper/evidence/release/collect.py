# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Collect audited paper_reentry.py directories into a fresh CPU replay package."""
from __future__ import annotations

import argparse
from copy import deepcopy
import gzip
import json
from pathlib import Path
import re
import tempfile
from types import SimpleNamespace

from verify import (CAMPAIGN_LOGS, DETECTOR_FILES, PROBES, START, START_COMMIT, START_ERROR, START_FAILURE, START_MANIFEST,
                    checksum_text, compact_table, coverage_table, digest, equal, file_name, parse, probe_table,
                    require, subset, verify)
import paper_reentry as runner

FIELDS = (
    "schema_version", "build", "device", "bz", "radii", "region", "hashes", "chunk", "tiles",
    "telemetry_level", "stats_v2", "verdict", "early_exit_enabled", "early_exit_taken",
    "overflow_counters", "host_tileop_counters", "cuda_stage_timings_seconds", "timings_seconds",
)
PATHS = ("sample_manifest_path", "tile_sample_path", "span_cert_path")
PAYLOADS = ("samples.tiles.jsonl", "samples.manifest.json", "profile.json", "campaign.stdout.log")


def load(path):
    return parse(path.read_bytes())


def safe(raw):
    # No remote paths, addresses, provider IDs or authentication material in
    # published values. Input fields also pass through explicit projections.
    require(not re.search(rb'[/\\]|@|\b[0-9]+(?:\.[0-9]+){3}\b|password|api[_-]?key|token|uuid',
                          raw, re.I), "unexpected path or private metadata")


def preserve(folder, raw, kind):
    safe(raw)
    key = digest(raw)
    path = folder / file_name(key, kind)
    if not path.exists():
        with path.open("xb") as fh, gzip.GzipFile(filename="", fileobj=fh, mode="wb", mtime=0) as out:
            out.write(raw)
    return key


def check_manifest(root):
    files = {}
    for line in (root / "SHA256SUMS").read_text().splitlines():
        value, name = line.split("  ", 1)
        require(name not in files, "duplicate checksum")
        files[name] = value
    actual = {}
    for path in root.rglob("*"):
        require(not path.is_symlink(), "unexpected symlink")
        if path.is_file() and path != root / "SHA256SUMS":
            actual[path.relative_to(root).as_posix()] = digest(path.read_bytes())
    require(actual == files, "input checksum or file set mismatch")
    return digest((root / "SHA256SUMS").read_bytes())


def collect_detector(home, spec, status, args, remote, replay):
    """The first pass wrote to the same paths before the runner moved it."""
    source = home / "detector"
    equal(sorted(p.name for p in source.iterdir()), sorted(DETECTOR_FILES), "detector inventory")
    hashes = {name: digest((source / name).read_bytes()) for name in DETECTOR_FILES}
    for name in ("samples.manifest.json", "samples.tiles.jsonl"):
        equal(hashes[name], digest((home / name).read_bytes()), "detector and replay samples")
    p = load(source / "profile.json")
    cmd = spec["detector_command"]
    verdict = runner.validate_profile(p, spec, cmd, args, remote, first_pass=True)
    require(verdict == replay["verdict"] == "SPANNING", "detector disagreement")
    require(not p["overflow_diagnostics"] and "spanning_trace" not in p, "unexpected detector diagnostics")
    for key in FIELDS:
        if key in ("timings_seconds", "cuda_stage_timings_seconds"):
            continue
        expected = replay[key] if key != "stats_v2" else {**replay[key], "span_cert_path": ""}
        equal(p[key], expected, f"detector and trace {key}")
    process = load(source / "campaign.process.json")
    subset(process, command=cmd, returncode=0, timed_out=False)
    timing = dict(external_wall_seconds=process["elapsed_seconds"], peak_group_rss_bytes=process["peak_group_rss_bytes"])
    equal(status["detector"], dict(**timing, observed_verdict=verdict, profile_sha256=hashes["profile.json"]),
          "first-pass process")
    return dict(**timing, verdict=verdict, original_sha256=hashes, timings_seconds=p["timings_seconds"],
                cuda_stage_timings_seconds=p["cuda_stage_timings_seconds"])


def collect_row(root, folder, spec, status, args):
    home = root / "rows" / spec["row_id"]
    p = load(home / "profile.json")
    deferred = "detector_command" in spec
    double = deferred and p["verdict"] == "SPANNING"
    cmd = spec["detector_command"] if deferred and not double else spec["command"]
    remote = Path(cmd[cmd.index("--profile") + 1]).parent
    require((home / "detector").exists() == ("detector" in status) == double, "missing or extra detector")
    equal(load(home / "row.json"), status, "final row")
    subset(load(home / "campaign.process.json"), command=cmd, returncode=0, timed_out=False,
           elapsed_seconds=status["external_wall_seconds"], peak_group_rss_bytes=status["peak_group_rss_bytes"])
    outcome = runner.validate_profile(p, spec, cmd, args, remote)
    require(not p["overflow_diagnostics"], "overflow diagnostics must be empty")
    positive = outcome == "SPANNING"
    grade = "SPAN_PROOF_PASS" if positive else "TILE_SAMPLE_AUDIT_PASS"
    subset(status, execution_status="COMPLETED", canonical_grade=grade, observed_verdict=outcome,
           boundary_status="BUILTIN_AND_INDEPENDENT_PASS", sample_check_status="PASS",
           manifested_regenerated_count=512, sample_seed=spec["sample_seed"], bz=p["bz"])
    equal(runner.validate_boundary((home / "boundary.stdout.log").read_text(), spec), p["bz"], "BZ")
    equal(load(home / "boundary.json"), {**p["radii"], **p["bz"]}, "boundary sidecar")
    cert = home / "span-cert.json"
    require(cert.is_file() == positive, "wrong path presence")
    report = load(home / "report.json")
    subset(report, errors=[], status=grade)
    metadata = load(home / "samples.manifest.json")
    subset(metadata["artifacts"], tile_sample_path=str(remote / "samples.tiles.jsonl"))
    bundle = load(home / "bundle.json")
    equal(bundle["profile"], p, "embedded profile")
    equal(bundle["sample_audit"]["manifest"], metadata, "embedded manifest")
    subset(bundle["row"], **p["radii"], verdict=outcome, region="full-octant", row_class="audit")
    subset(bundle["sample_audit"], status="PASS", sample_count=512)
    payloads = list(PAYLOADS)
    if positive:
        payloads.append("span-cert.json")
        subset(status, certificate_status="PASS")
        equal(bundle["span_certificate"], {**load(cert), "present": True}, "embedded path")
        if args.bundle == "probe36":
            subset(status, certificate_points=len(load(cert)["path"]), certificate_sha256=digest(cert.read_bytes()))
        preserve(folder, cert.read_bytes(), "path")
    else:
        require("span_certificate" not in bundle, "certificate on a negative row")
        if args.bundle == "probe36":
            subset(status, certificate_status="NOT_APPLICABLE")
            require(not ({"certificate_points", "certificate_sha256"} & status.keys()), "negative probe certificate")
    require(len(payloads) == len(bundle["artifacts"]), "unexpected artifact count")
    seen = set()
    for artifact in bundle["artifacts"]:
        name = Path(artifact["path"]).name
        require(name in payloads and name not in seen, "unexpected artifact")
        seen.add(name)
        raw = (home / name).read_bytes()
        subset(artifact, sha256=digest(raw), size_bytes=len(raw), path=str(remote / name))
    hashes = {name: digest((home / name).read_bytes()) for name in [
        *payloads, "report.json", "bundle.json", "row.json", "boundary.json", "campaign.process.json"]}
    preserve(folder, (home / "samples.tiles.jsonl").read_bytes(), "samples")
    projection = {k: deepcopy(p[k]) for k in FIELDS}
    for k in PATHS:
        projection["stats_v2"][k] = Path(p["stats_v2"][k]).name
    metadata["artifacts"]["tile_sample_path"] = "samples.tiles.jsonl"
    row = dict(id=spec["id"], seed_decimal=str(status["sample_seed"]), original_sha256=hashes,
               external_wall_seconds=status["external_wall_seconds"],
               peak_group_rss_bytes=status["peak_group_rss_bytes"], measurement=projection,
               manifest=metadata, report=report)
    if double:
        row["detector"] = collect_detector(home, spec, status, args, remote, p)
    if spec["id"] == "cal36-w15787" and positive:
        row["spanning_trace"] = p["spanning_trace"]
    return row


def interrupted_row(root, spec, state):
    home = root / "rows" / spec["row_id"]
    identity = dict(id=spec["row_id"], required=spec["required"])
    if spec["id"] != START_FAILURE["id"]:
        equal(state, dict(**identity, execution_status="BLOCKED_DEPENDENCY"), "blocked row")
        require(not home.exists(), "unexpected blocked-row files")
        return dict(id=spec["id"], execution_status=state["execution_status"])
    equal(state, dict(**identity, execution_status="FAILED", boundary_status="MISSING", canonical_grade=None,
                      certificate_status="MISSING", error="ReentryError: " + START_ERROR, expected_verdict=None,
                      sample_check_status="MISSING", sample_seed=spec["sample_seed"]), "interrupted row")
    equal(load(home / "row.json"), state, "interrupted row status")
    equal(sorted(p.name for p in home.iterdir()), sorted((*CAMPAIGN_LOGS, "row.json")), "failed artifacts")
    p = load(home / "campaign.process.json")
    subset(p, command=spec["command"], error=START_ERROR)
    receipt = dict(id=spec["id"], execution_status=state["execution_status"], reason=p["error"],
                   external_wall_seconds=p["elapsed_seconds"], peak_group_rss_bytes=p["peak_group_rss_bytes"],
                   rss_guard_gib=p["rss_guard_gib"], returncode=p["returncode"], timed_out=p["timed_out"],
                   process_sha256=digest((home / "campaign.process.json").read_bytes()),
                   row_sha256=digest((home / "row.json").read_bytes()))
    equal(receipt, START_FAILURE, "failed process")
    return receipt


def collect_run(root, folder, label=None):
    fingerprint = check_manifest(root)
    plan = load(root / "plan.json")
    result = load(root / "result.json")
    args = SimpleNamespace(bundle=plan["bundle"], source_sha=plan["source_sha"], expected_gpu=plan["expected_gpu"])
    require(args.bundle in ("probe36", "replay32", "k36", "k40"), "expected paper_reentry.py run")
    subset(result, mode="static-annulus", source_sha=args.source_sha, bundle=args.bundle,
           expected_gpu=args.expected_gpu, cuda_arch=plan["cuda_arch"])
    partial = label == START
    require(partial == (fingerprint == START_MANIFEST), "probe-start is reserved for one sealed archive")
    if partial:
        equal(len((root / "SHA256SUMS").read_text().splitlines()), 311, "interrupted archive size")
        subset(result, status="PARTIAL_FAILED", required_core_complete=False, paper_acceptance="PER_ROW_ONLY",
               source_sha=START_COMMIT, bundle="probe36", expected_gpu="NVIDIA GeForce RTX 4090",
               cuda_arch="sm_89", error="ReentryError: " + START_ERROR)
    else:
        subset(result, status="EXECUTION_TARGET_COMPLETE", required_core_complete=True)
    subset(load(root / "source.json"), commit=args.source_sha, kind="clean-git")
    subset(load(root / "gpu-identity.json"), cuda_arch=plan["cuda_arch"], name=args.expected_gpu)
    specs = plan["executions"]
    names = [s["id"] for s in specs]
    deferred = any("detector_command" in spec for spec in specs)
    if deferred:
        require(args.bundle == "probe36" and all("detector_command" in spec for spec in specs),
                "only a complete probe plan can defer tracing")
    if partial:
        equal(names, list(PROBES), "original probe membership")
    # replay32 is a single ordered warmup + three-run experiment. Its
    # controller deliberately rejects selection of any subset.
    manifest = runner.manifest(args.bundle, () if args.bundle == "replay32" else names)
    equal(plan["manifest"]["geometries"], manifest["geometries"], "scheduled geometries")
    suffix = f'k{specs[0]["k_sq"]}'
    binaries = {**load(root / f"executables-{suffix}.json"), **load(root / "executables-verification.json")}
    tests = []
    for test in load(root / f"tests-{suffix}.json"):
        subset(test, returncode=0, execution_status="COMPLETED")
        tests.append({k: test[k] for k in ("name", "gpu_scope", "coverage_status", "returncode")})
    equal([t["name"] for t in tests], manifest["cuda_tests"], "campaign test inventory")
    attempt = dict(commit=args.source_sha, bundle=args.bundle, gpu=args.expected_gpu, arch=plan["cuda_arch"],
                   original_manifest_sha256=fingerprint, binaries_sha256=binaries, tests=tests,
                   planned=names, rows=[], skipped_after_moat=[])
    if args.bundle == "probe36":
        attempt.update(defer_trace=deferred, execution_status=result["status"],
                       required_core_complete=result["required_core_complete"])
    if partial:
        attempt["unfinished"] = []
    if args.bundle in ("k36", "probe36"):
        subset(result, tile_capture="DIAGNOSTIC_TILE_COMPARISON_PASS")
        capture = (root / "capture/tiles.stdout.log").read_bytes()
        attempt["capture_sha256"] = preserve(folder, capture, "capture")
        subset(load(root / "capture/comparison.stdout.log"), status=result["tile_capture"],
               capture_sha256=digest(capture), commit=args.source_sha)
    for spec, state, scheduled in zip(specs, result["rows"], manifest["geometries"], strict=True):
        subset(spec, **scheduled, row_id=f"{spec['id']}/audit")
        subset(state, id=spec["row_id"])
        out = Path(spec["command"][0]).parents[1]
        equal(spec["command"], runner.command(out, spec, manifest), "frozen campaign command")
        if deferred:
            equal(spec["detector_command"], runner.detector_command(spec["command"]), "frozen detector command")
        if partial and spec["id"] in list(PROBES)[6:]:
            attempt["unfinished"].append(interrupted_row(root, spec, state))
            continue
        if state["execution_status"] == "SKIPPED_AFTER_MOAT":
            subset(state, canonical_grade=None, after_spanning=scheduled["after_spanning"])
            equal(load(root / "rows" / spec["row_id"] / "row.json"), state, "skipped row")
            attempt["skipped_after_moat"].append(spec["id"])
            continue
        attempt["rows"].append(collect_row(root, folder, spec, state, args))
    return attempt


def collect(sources, output, build, ranks=None):
    require(not output.exists(), "choose a fresh output directory")
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        folder = Path(tmp) / "measurements"
        folder.mkdir()
        attempts = {}
        for item in sources:
            label, path = item.split("=", 1)
            require(re.fullmatch("[a-z][a-z0-9-]{0,31}", label) and label not in attempts, "duplicate or bad label")
            attempts[label] = collect_run(Path(path), folder, label)
        raw = (json.dumps(attempts, indent=2, allow_nan=False) + "\n").encode()
        safe(raw)
        (folder / "records.json").write_bytes(raw)
        (folder / "runs.csv").write_bytes(compact_table(attempts))
        probes = probe_table(attempts)
        if probes:
            (folder / "probe.csv").write_bytes(probes)
        (folder / "coverage.csv").write_bytes(coverage_table(folder, attempts))
        (folder / "SHA256SUMS").write_text(checksum_text(folder))
        verify(folder, build, ranks)
        folder.rename(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="a new directory")
    parser.add_argument("--build", type=Path, required=True, help="CMake build directory for verification")
    parser.add_argument("--ranks", type=Path, help="optional executable compiled from check_ranks.cpp")
    parser.add_argument("sources", nargs="+", metavar="label=directory", help="unpacked, verified run")
    args = parser.parse_args()
    collect(args.sources, args.out, args.build, args.ranks)


if __name__ == "__main__":
    main()
