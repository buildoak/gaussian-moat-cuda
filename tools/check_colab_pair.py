#!/usr/bin/env python3
"""Check Colab static-annulus timings after the small audit has passed separately."""

import argparse
import base64
import gzip
import hashlib
import io
import json
import math
from pathlib import Path
import re
from statistics import median
import subprocess
import sys
import zlib

POSTFLIGHT = Path(__file__).resolve().parents[1] / "verification/postflight/postflight_orchestrate.py"
PROFILES = [f"profile{i}.json" for i in range(4)]
RADII = {"k_sq": 36, "r_inner": 1048576, "r_outer": 1056768, "width": 8192}
TILES = 107490
COUNTERS = {f"{k}_overflow_count": 0 for k in ("k1_cand", "k4_prime", "k4_group", "k5_port")}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def extract(log, out, commit):
    out.mkdir(mode=0o700, parents=True, exist_ok=False)
    remaining = {*PROFILES, "manifest.json", "samples.jsonl"}
    trials = {}
    markers = []
    source = driver = None
    with log.open(encoding="utf-8") as stream:
        for line in stream:
            if line.startswith("Source "):
                require(source is None and re.fullmatch(f"Source {commit} [0-9a-f]{{64}}", line.strip()),
                        "unexpected source revision or multiple runs")
                source = line.split()[2]
            elif line.startswith("Repeat driver SHA256 "):
                require(driver is None and re.fullmatch(r"Repeat driver SHA256 [0-9a-f]{64}", line.strip()),
                        "unexpected or duplicate repeat driver")
                driver = line.split()[3]
            elif line.startswith("SMOKE_PASS "):
                markers.append("SMOKE_PASS")
            elif line.strip() in ("GM_REMOTE_PASS", "GM_BENCH_PASS"):
                markers.append(line.strip())
                if markers[-1] == "GM_BENCH_PASS":
                    require(not remaining and len(trials) == 4, "premature benchmark completion")
            elif line.startswith("GMTRIAL "):
                _, index, digest = line.split()
                require(index in {"0", "1", "2", "3"} and index not in trials,
                        "bad or duplicate trial")
                trials[index] = digest
            elif line.startswith("GMBENCH "):
                _, name, digest, encoded = line.split()
                require(name in remaining, f"unexpected or duplicate file {name}")
                remaining.remove(name)
                packed = base64.b64decode(encoded, validate=True)
                with gzip.GzipFile(fileobj=io.BytesIO(packed)) as archive:
                    raw = archive.read(16 * 1024**2 + 1)
                require(0 < len(raw) <= 16 * 1024**2 and hashlib.sha256(raw).hexdigest() == digest,
                        f"bad size or digest for {name}")
                (out / name).write_bytes(raw)
    require(source and driver and markers == ["SMOKE_PASS", "GM_REMOTE_PASS", "GM_BENCH_PASS"],
            "missing or out-of-order completion markers")
    samples = hashlib.sha256((out / "samples.jsonl").read_bytes()).hexdigest()
    require(set(trials.values()) == {samples}, "trial samples differ")
    return source, driver, samples


def check_profile(p, gpu, commit):
    arch = {"G4": "sm_120", "L4": "sm_89", "T4": "sm_75"}[gpu]
    name = p["device"]["name"]
    device_ok = {"T4": name in {"Tesla T4", "NVIDIA T4"}, "L4": name == "NVIDIA L4",
                 "G4": "Blackwell" in name}[gpu]
    require(device_ok
            and p["build"]["commit"] == commit and p["build"]["cuda_arch"] == arch
            and p["build"]["identity"] == f"campaign_main_cuda:{commit}:{arch}",
            f"unexpected {gpu} build or device")
    require(p["radii"] == RADII and p["region"] == "full-octant" and p["chunk"]["target_tiles"] == 4096
            and p["telemetry_level"] == "audit" and p["stats_v2"]["tile_samples_written"] == 512
            and not p["artifacts"]["span_cert_path"] and p["snapshot_enabled"] is False,
            "unexpected benchmark settings")
    tiles = p["tiles"]
    require(p["early_exit_enabled"] is False and p["early_exit_taken"] is False
            and tiles["active"] == tiles["produced"] == tiles["ingested"] == TILES
            and p["verdict"] in {"SPANNING", "MOAT"}, "incomplete ingest or invalid verdict")
    bz = p["bz"]
    require(bz["method"] == "exact-integer-bz" and bz["checked"] is True and bz["clean"] is True
            and bz["override_used"] is False and bz["bad_norm_count"] == 0
            and p["overflow_counters"] == COUNTERS and not p["overflow_diagnostics"]
            and p["host_tileop_counters"] == {"emitted_overflow_bit_count": 0},
            "boundary check or overflow failure")
    times = p["timings_seconds"]
    for key in ("total", "cuda_k1_k5", "compositor"):
        require(math.isfinite(times[key]) and 0 < times[key] <= times["total"], f"invalid {key} time")
    return {k: p[k] for k in ("hashes", "tiles", "verdict", "bz", "stats_v2", "command")}


def verify(log, out, build, commit, gpu, rate):
    require(math.isfinite(rate) and rate > 0, "expected positive CU/hour")
    source, driver, samples = extract(log, out, commit)
    profiles = [json.loads((out / f).read_bytes()) for f in PROFILES]
    rows = [check_profile(p, gpu, commit) for p in profiles]
    require(all(row == rows[0] for row in rows), "trial inputs, hashes or results differ")
    manifest = json.loads((out / "manifest.json").read_bytes())
    require(manifest["sample_count"] == 512 and all(manifest[k] == v for k, v in RADII.items()),
            "sample manifest mismatch")

    # All four trials produced the same sample bytes. Regenerate once per GPU.
    checks = out / "postflight"
    subprocess.run([
        sys.executable, POSTFLIGHT, "--profiles", out / PROFILES[-1],
        "--samples", out / "samples.jsonl", "--sample-manifest", out / "manifest.json",
        "--tile-sample-check", build / "tile_sample_check",
        "--postflight-check", build / "postflight_check",
        "--row-class", "audit", "--fail-on-reject", "--no-normalize", "--out-dir", checks,
    ], check=True)
    report = json.loads((checks / "profile3.postflight.report.json").read_bytes())
    require(report["status"] == "TILE_SAMPLE_AUDIT_PASS"
            and report["detail"]["sample_audit"] == report["detail"]["run_contract"] == "PASS",
            "no independent tile sample audit")

    timed = [p["timings_seconds"] for p in profiles[1:]]
    medians = {k: median(t[k] for t in timed) for k in ("total", "cuda_k1_k5", "compositor")}
    speeds = [TILES / t["total"] for t in timed]
    summary = {
        "gpu": profiles[0]["device"]["name"], "commit": commit, "payload_sha256": source,
        "driver_sha256": driver, "samples_sha256": samples,
        "grid": rows[0]["hashes"]["grid"], "audit": report["status"],
        "tiles": TILES, "cu_per_hour": rate, "warmup_s": profiles[0]["timings_seconds"]["total"],
        "timed_s": [t["total"] for t in timed], "median_s": medians,
        "tiles_per_s": median(speeds), "tiles_per_s_range": [min(speeds), max(speeds)],
        "tiles_per_cu": median(speeds) * 3600 / rate,
    }
    return summary, (source, driver, samples, rows[0], manifest)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--build", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True, help="new directory")
    cards = ("g4", "l4", "t4")
    for card in cards:
        parser.add_argument(f"--{card}", type=Path, help="log file")
        parser.add_argument(f"--{card}-rate", type=float, help="observed CU/hour")
    args = parser.parse_args()
    require(re.fullmatch("[0-9a-f]{40}", args.commit), "expected a full commit hash")
    require(any(getattr(args, card) for card in cards), "provide a G4, L4 or T4 log and its CU/hour rate")
    args.out.mkdir(mode=0o700, parents=True, exist_ok=False)
    results = {}
    reference = None
    for card in cards:
        gpu = card.upper()
        log, rate = getattr(args, card), getattr(args, f"{card}_rate")
        require((log is None) == (rate is None), f"provide both log and rate for {gpu}")
        if log is None:
            continue
        results[gpu], key = verify(log, args.out / gpu, args.build.resolve(), args.commit, gpu, rate)
        require(reference is None or reference == key, "GPU benchmark inputs or results differ")
        reference = key
    if "T4" in results:
        for gpu in ("G4", "L4"):
            if gpu in results:
                results[f"{gpu}_over_T4"] = {
                    k: results[gpu][k] / results["T4"][k] for k in ("tiles_per_s", "tiles_per_cu")
                }
    report = json.dumps(results, indent=2, allow_nan=False)
    (args.out / "summary.json").write_text(report + "\n")
    print(report)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, EOFError, zlib.error, subprocess.CalledProcessError) as exc:
        sys.exit(f"REJECT: {exc}")
