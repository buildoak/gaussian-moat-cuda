#!/usr/bin/env python3
"""Extract a single Colab smoke run and verify its static-annulus evidence locally."""

import argparse
import base64
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import subprocess
import sys
import zlib

ROOT = Path(__file__).resolve().parents[1]
CAPTURE_CHECK = ROOT / "tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/check_tile_capture.py"
POSTFLIGHT = ROOT / "verification/postflight/postflight_orchestrate.py"
FILES = {"capture.json", "profile.json", "samples.jsonl", "manifest.json", "span.json", "campaign.log"}
RADII = {"k_sq": 36, "r_inner": 262144, "r_outer": 270336, "width": 8192}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def extract(log, out, commit):
    remaining = FILES.copy()
    diagnostics = {
        "cuda_vs_cpu_diff: 64 tile(s) matched M4 debug parity",
        "cuda_vs_cpu_diff: 64 tile(s) matched K1-K5 full TileOp parity",
    }
    source_seen = False
    finished = False
    out.mkdir(mode=0o700, parents=True, exist_ok=False)
    with log.open(encoding="utf-8") as stream:
        for line in stream:
            if line.startswith("Source "):
                require(not source_seen and re.fullmatch(f"Source {commit} [0-9a-f]{{64}}", line.strip()),
                        "unexpected source revision or multiple runs")
                source_seen = True
            elif line.strip() in diagnostics:
                diagnostics.remove(line.strip())
            elif line.strip() == "GM_REMOTE_PASS":
                require(source_seen and not remaining and not diagnostics and not finished,
                        "missing diagnostics, duplicate or premature completion")
                finished = True
            elif line.startswith("GMFILE "):
                _, name, digest, data = line.rstrip().split(" ")
                require(name in remaining, f"unexpected or duplicate file {name}")
                remaining.remove(name)
                packed = base64.b64decode(data, validate=True)
                with gzip.GzipFile(fileobj=io.BytesIO(packed)) as archive:
                    raw = archive.read(16 * 1024**2 + 1)
                require(0 < len(raw) <= 16 * 1024**2, f"invalid size for {name}")
                require(hashlib.sha256(raw).hexdigest() == digest, f"hash mismatch for {name}")
                (out / name).write_bytes(raw)
    require(finished, "missing GM_REMOTE_PASS")


def verify(out, build, commit, gpu="T4"):
    arch = {"T4": "75", "L4": "89", "G4": "120"}[gpu]
    capture = subprocess.check_output(
        [sys.executable, CAPTURE_CHECK, out / "capture.json", "--commit", commit])
    (out / "capture-check.json").write_bytes(capture)
    result = json.loads(capture)
    name = result["device"]
    device_ok = {"T4": name in {"Tesla T4", "NVIDIA T4"}, "L4": name == "NVIDIA L4",
                 "G4": "Blackwell" in name}[gpu]
    require(result["status"] == "DIAGNOSTIC_TILE_COMPARISON_PASS" and
            len(result["tiles"]) == 7 and result["cuda_arch"] == arch and device_ok, "unexpected capture")

    profile = json.loads((out / "profile.json").read_bytes())
    require(profile["build"]["commit"] == commit and profile["build"]["cuda_arch"] == "sm_" + arch
            and profile["device"]["name"] == result["device"], "wrong profile build/device")
    require(profile["radii"] == RADII and profile["region"] == "full-octant"
            and profile["telemetry_level"] == "audit" and profile["verdict"] == "SPANNING"
            and profile["chunk"]["target_tiles"] == 4096
            and profile["bz"]["method"] == "exact-integer-bz", "unexpected campaign")
    tiles = profile["tiles"]
    require(profile["early_exit_enabled"] is False and profile["early_exit_taken"] is False
            and 27216 == tiles["active"] == tiles["produced"] == tiles["ingested"],
            "wrong grid size or incomplete ingest")
    stdout = (out / "campaign.log").read_text().splitlines()
    for line in ("  K_SQ: 36", "  R_inner: 262144, R_outer: 270336", "  early-exit: disabled",
                 "  tile_samples_written: 512", "VERDICT: SPANNING",
                 *(f"  {k} tiles: {tiles[k]}" for k in ("active", "produced", "ingested"))):
        require(stdout.count(line) == 1, f"campaign log mismatch for {line.strip()}")
    manifest = json.loads((out / "manifest.json").read_bytes())
    require(manifest["sample_count"] == profile["stats_v2"]["tile_samples_written"] == 512,
            "expected 512 samples")
    require(all(manifest[k] == v for k, v in RADII.items()), "sample radii mismatch")

    checks = out / "postflight"
    subprocess.run([
        sys.executable, POSTFLIGHT, "--profiles", out / "profile.json",
        "--samples", out / "samples.jsonl", "--sample-manifest", out / "manifest.json",
        "--span-cert", out / "span.json", "--log", out / "campaign.log",
        "--tile-sample-check", build / "tile_sample_check",
        "--postflight-check", build / "postflight_check",
        "--row-class", "audit", "--claim-proof-required", "--fail-on-reject",
        "--no-normalize", "--out-dir", checks,
    ], check=True)
    report = json.loads((checks / "profile.postflight.report.json").read_bytes())
    require(report["status"] == "SPAN_PROOF_PASS" and all(
        report["detail"][k] == "PASS" for k in ("run_contract", "sample_audit", "span_proof")
    ), "incomplete postflight checks")
    print(f'{result["device"]}: 7 captures, {tiles["ingested"]} tiles, 512 samples, '
          f'{report["detail"]["span_certificate_points"]} coordinates. {report["status"]}')
    for warning in report["warnings"]:
        print("Postflight warning:", warning, file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--gpu", choices=["T4", "L4", "G4"], default="T4")
    parser.add_argument("--build", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path, help="new directory")
    parser.add_argument("--commit", required=True, help="expected source revision")
    args = parser.parse_args()
    require(re.fullmatch(r"[0-9a-f]{40}", args.commit), "expected a full commit hash")
    extract(args.log, args.out, args.commit)
    verify(args.out, args.build.resolve(), args.commit, args.gpu)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, EOFError, zlib.error, subprocess.CalledProcessError) as exc:
        sys.exit(f"REJECT: {exc}")
