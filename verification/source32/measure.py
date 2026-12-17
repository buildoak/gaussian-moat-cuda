#!/usr/bin/env python3
"""Execute one optional K32 or K34 disk census, with a separate annulus audit."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "postflight"))
import paper_reentry as paper  # noqa: E402

pf = paper.pf
require = paper.require
OUTER = {32: 2823061, 34: 24289458}
SEEDS = dict(warmup=13971103112691592130, run1=4342401204238741835,
             run2=9262621938632954292, run3=2896008465357965691)
CONTROLS = {f"r{x}": x for x in (478, 768, 2048, 8192, 11319)}


def save(dest, data):
    with dest.open("x") as f:
        print(json.dumps(data, indent=2, sort_keys=True, allow_nan=False), file=f)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--overlap", action="store_true",
                   help="K=34 only, process each completed batch during the next dispatch")
    p.add_argument("--k-sq", type=int, choices=(32, 34), default=32)
    p.add_argument("case", choices=(*CONTROLS, *SEEDS))
    p.add_argument("--driver", type=Path, required=True)
    p.add_argument("--checks", type=Path, required=True)
    p.add_argument("--source-sha", required=True)
    p.add_argument("--gpu", dest="expected_gpu", required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--stop-unix", type=int, help="absolute UTC stop, seconds since epoch")
    args = p.parse_args()
    require(re.fullmatch("[0-9a-f]{40}", args.source_sha), "supply the full build commit")
    # The full profile check needs the architecture even on a fresh build.
    # Fail before spending a scan on an unsupported GPU name.
    k = args.k_sq
    paper.census_architecture(k, args.expected_gpu)
    require(not args.overlap or k == 34, "overlapped census requires K34")
    tag = f"source{k}"
    folder = args.out.resolve() / args.case
    vb = args.checks.resolve()
    driver = args.driver.resolve()
    require(driver.is_file() and vb.is_dir(), "missing build")
    full = args.case in SEEDS
    ro = CONTROLS.get(args.case, OUTER[k])
    seed = SEEDS.get(args.case, k)
    args.bundle = "replay32" if k == 32 else tag
    if k == 34 and full:
        require(args.stop_unix is not None, "supply an absolute stop for the large disk")
    verdict = "MOAT" if full else "SPANNING"
    row = dict(k_sq=k, r_inner=101, r_outer=ro, expected=verdict, sample_seed=seed)
    profile_path = folder / "profile.json"
    samples = folder / "samples.tiles.jsonl"
    manifest = folder / "samples.manifest.json"
    census = folder / f"{tag}.json"
    cert = None if full else folder / "span-cert.json"
    cmd = [str(driver), "--k-sq", str(k), "--r-inner", "101", "--r-outer", str(ro),
           "--region", "full-octant", "--chunk-size", "200000", "--telemetry", "audit",
           "--profile", str(profile_path), "--no-early-exit", "--tile-sample-count", "512",
           "--sample-seed", str(seed), "--sample-manifest", str(manifest),
           "--tile-sample-out", str(samples), "--exact-integer-bz",
           f"--{tag}", f"--{tag}-out", str(census)]
    if args.overlap:
        cmd.append("--overlap-compositor")
        if not full:
            # The larger controls use several batches, with some full columns taller than sixteen.
            cmd[cmd.index("--chunk-size")+1] = "16"
    if cert:
        cmd.extend([paper.IF_SPANNING, str(cert)])
    folder.mkdir(parents=True, exist_ok=False)
    stop = time.monotonic() + (args.stop_unix - time.time() if args.stop_unix else 5400)
    save(folder / "request.json", dict(command=cmd, source=args.source_sha, run=args.case,
                                      executable=hashlib.sha256(driver.read_bytes()).hexdigest(),
                                      start_utc=time.time(), stop_unix=args.stop_unix))

    def run(label, command):
        argv = list(map(str, command))
        limit = stop - time.monotonic()
        require(limit > 0, "time limit reached")
        t0 = time.monotonic()
        out = folder / (label + ".stdout.log")
        with out.open("xb") as f, (folder / (label + ".stderr.log")).open("xb") as err:
            child = subprocess.run(argv, stdout=f, stderr=err, timeout=limit)
        info = dict(returncode=child.returncode, elapsed=time.monotonic() - t0, command=argv)
        save(folder / (label + ".process.json"), info)
        child.check_returncode()
        return info, out.read_text().strip()

    elapsed = run("campaign", cmd)[0]["elapsed"]
    profile = pf.load_json(profile_path)
    data = pf.load_json(census)
    paper.fields(profile, dict(verdict=verdict, radii=paper.geometry(row),
                               early_exit_taken=False, early_exit_enabled=False,
                               telemetry_level="audit", command=cmd), "campaign")
    paper.fields(profile["build"], dict(commit=args.source_sha), "build")
    paper.fields(profile["device"], dict(name=args.expected_gpu), "device")
    paper.fields(profile["bz"], dict(checked=True, clean=True, override_used=False,
                                     bad_norm_count=0, method="exact-integer-bz"), "BZ")
    size = profile["tiles"]["active"]
    paper.fields(profile["tiles"], dict(produced=size, ingested=size), "completion")
    paper.fields(data["summary"], dict(tiles=size, meets_outer=not full), "census")
    require(len(profile["overflow_counters"]) == 4 and
            all(type(x) is int and x == 0 for x in profile["overflow_counters"].values()) and
            profile["host_tileop_counters"]["emitted_overflow_bit_count"] == 0, "overflow")
    _, text = run("boundary", [sys.executable, "-B",
                               paper.ROOT / "tiles-maxxing/cpp-campaign-v2/scripts/bz_check.py",
                               "--k-sq", str(k), "--r-inner", "101", "--r-outer", ro])
    if full:
        paper.validate_profile(profile, row, cmd, args, folder)
        paper.validate_boundary(text, row)
        paper.validate_samples(row, pf.load_json(manifest), samples)
    sample_run, text = run("tile-sample", [vb / "tile_sample_check",
                                           "--manifest", manifest, "--samples", samples])
    require(text == f"tile sample check PASS: checked={min(size,512)} manifest=checked",
            "wrong sample count")
    if cert:
        run("span-cert", [vb / "span_cert_check", cert])
    args_k = ["--k-sq", k] if k == 34 else []
    _, checked = run("census", [vb / "source32_check", *args_k, "--outer", ro,
                                 "--census", census, "--samples", samples])
    paper.fields(json.loads(checked), dict(status="DIAGNOSTIC_NON_CLAIM",
                                           direct_shell_check=not full, prefix_checked=True,
                                           checked_samples=min(size, 512),
                                           reported_summary=data["summary"]), "supplement")
    if full:
        # Canonical postflight grades the regular static-annulus verdict
        # only. Source statistics remain diagnostic even after a pass.
        shape = pf.build_row(profile, profile_path, "audit", "audit", False)
        bundle = pf.build_bundle(profile_path, profile, shape, None, manifest, samples,
                                 None, folder / "campaign.stdout.log", sample_run)
        save(folder / "bundle.json", bundle)
        report = folder / "report.json"
        child, _ = run("postflight", [vb / "postflight_check", folder / "bundle.json",
                                      "--report", report])
        paper.base.accept_report(pf.load_json(report), verdict, child)

    result = dict(status="DIAGNOSTIC_NON_CLAIM", case=args.case, measured_wall=elapsed,
                  engine=profile["timings_seconds"]["total"], census=data["summary"],
                  disk_count=data["summary"]["source_primes"] + data["prefix"]["strict_inner"])
    save(folder / "measurement.json", result)
    print(json.dumps(result, sort_keys=True))


if __name__ == "__main__":
    main()
