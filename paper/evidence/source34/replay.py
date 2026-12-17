#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Verify, import or replay the K=34 diagnostic census on a CPU."""
from __future__ import annotations

import argparse
import csv
import gzip
from io import StringIO
import json
import os
from pathlib import Path
import sys
import tempfile

sys.dont_write_bytecode = True
import audit34 as a  # noqa: E402
import receipt34 as receipt  # noqa: E402
from collect import safe  # noqa: E402
from verify import checksum_text, digest, equal, file_name, parse, require, subset  # noqa: E402


def payload(root, key, kind, expected):
    name = file_name(key, kind)
    expected.add(name)
    raw = gzip.decompress((root / name).read_bytes())
    equal(digest(raw), key, "payload " + kind)
    safe(raw)
    return raw


def check_execution(case, row, header, census, cert):
    mode, name, ro = case
    hashes = row["original_sha256"]
    profile, processes, req = row["measurement"], row["processes"], row["request"]
    commands = receipt.commands(*case)
    subset(row, id=name, mode=mode, seed_decimal=str(a.seed(ro)))
    equal(profile["command"], commands["campaign"], "command")
    equal(req, dict(run=name, source=a.REVISION, executable=header["executables"]["campaign_main_cuda"],
                    command=commands["campaign"], start_utc=req["start_utc"], stop_unix=req["stop_unix"]),
          "request and driver")
    equal(sorted(processes), sorted(commands), "process inventory")
    for label, cmd in commands.items():
        item = processes[label]
        equal(item, dict(command=cmd, returncode=0, elapsed=item["elapsed"]), label + " process")
        require(a.clock(item["elapsed"]) > 0, "empty process time")
    equal(processes["campaign"]["elapsed"], row["external_wall_seconds"], "process clock")
    progress = row["progress_unix"]
    equal(digest(receipt.progress(mode, ro, progress)), hashes["campaign.stderr.log"], "batch progress")
    require(int(req["start_utc"]) <= progress[0] and progress[-1] < req["stop_unix"], "progress interval")
    a.clocks(mode, profile, census, row["external_wall_seconds"])
    result = dict(case=name, census=census["summary"], disk_count=census["summary"]["source_primes"]+634,
                  engine=profile["timings_seconds"]["total"], measured_wall=row["external_wall_seconds"],
                  status=a.STATUS)
    equal(digest(receipt.canonical(result)), hashes["measurement.json"], "measurement bytes")
    equal(row["disk_count"], result["disk_count"], "strict interior counted once")
    report = a.census_report(ro, census)
    out = (json.dumps(report, sort_keys=True, separators=(",", ":")) + "\n").encode()
    equal(digest(out), hashes["census.stdout.log"], "original checker output")
    text = f"tile sample check PASS: checked={report['checked_samples']} manifest=checked\n"
    equal(digest(text.encode()), hashes["tile-sample.stdout.log"], "original sample result")
    if ro == a.FULL:
        subset(row["report"], status="TILE_SAMPLE_AUDIT_PASS", errors=[])
        subset(row["report"]["detail"], claim_id="profile", row_class="audit", verdict="MOAT",
               sample_audit="PASS", run_contract="PASS", span_proof="NOT_PRESENT")
        for file in ("report.json", "postflight.stdout.log"):
            equal(digest(receipt.canonical(row["report"])), hashes[file], "original postflight report")
    else:
        equal(row["report"], None, "control postflight")
        points = len(parse(cert)["path"])
        text = f"span certificate PASS: points={points}\n"
        equal(digest(text.encode()), hashes["span-cert.stdout.log"], "original path result")


def agreement(left, right):
    """The only census field allowed to differ is timings_seconds."""
    (serial, c1), (overlap, c2) = left, right
    for k in (a.SAMPLES, a.PATH):
        equal(serial["original_sha256"][k], overlap["original_sha256"][k], "paired " + k)
    equal(serial["manifest"], overlap["manifest"], "paired manifests")
    for field in ("radii", "tiles", "hashes", "stats_v2", "spanning_trace", "verdict", "bz"):
        equal(serial["measurement"][field], overlap["measurement"][field], "paired " + field)
    equal({k: v for k, v in c1.items() if k != "timings_seconds"},
          {k: v for k, v in c2.items() if k != "timings_seconds"}, "paired census")


def summary(case, row, census):
    mode, name, ro = case
    s = census["summary"]
    timing = census["timings_seconds"]
    p = row["measurement"]
    return dict(mode=mode, case=name, outer=ro, verdict=p["verdict"], samples=len(census["samples"]),
                tiles=s["tiles"], in_disk=s["shell_primes"]+634, reachable=row["disk_count"],
                a=s["a"], b=s["b"], norm_sq=s["max_norm_sq"], outer_contact=s["meets_outer"],
                engine_s=p["timings_seconds"]["total"], external_s=row["external_wall_seconds"],
                device_census_s=timing["device"], reducer_s=timing["reducer"], prefix_s=timing["prefix"],
                direct_shell_check=ro != a.FULL, status=a.STATUS)


def check(root, build, ranks, writing=False):
    expected = {"records.json"}
    if not writing:
        expected.update(("runs.csv", "SHA256SUMS"))
        sums = checksum_text(root)
        require((root / "SHA256SUMS").read_bytes() == sums.encode(), "package checksum mismatch")
    raw = (root / "records.json").read_bytes()
    safe(raw)
    data = parse(raw)
    receipt.check_header(data)
    payload(root, receipt.WINDOW_HASH, "windows", expected)
    a.audit.check_tables(a.audit.ROOT)
    gpu = data["versions"]["gpu"]
    print(f"K=34  {gpu}  {a.REVISION}")
    results = []
    for case, row in zip(a.CASES, data["rows"], strict=True):
        mode, name, ro = case
        print(f"Checking {mode} {name}", flush=True)
        hashes = row["original_sha256"]
        samples = payload(root, hashes[a.SAMPLES], "samples", expected)
        weights = payload(root, hashes[a.CENSUS], "census", expected)
        census = parse(weights)
        cert = payload(root, hashes[a.PATH], "path", expected) if ro != a.FULL else None
        check_execution(case, row, data, census, cert)
        a.check_profile(mode, ro, row["measurement"], gpu)
        sites = a.check_samples(ro, row["measurement"], row["manifest"], samples)
        equal([(w["i"], w["j"]) for w in census["samples"]], sites, "weight order / addresses")
        if mode == "serial":
            serial = row, census
        else:
            if ro != a.FULL:
                agreement(serial, (row, census))
            # One direct CPU flood per radius suffices after comparing both runs.
            a.replay_cpu(ro, row, samples, weights, cert, build, ranks)
        results.append(summary(case, row, census))
    equal(sorted(p.name for p in root.iterdir()), sorted(expected), "package inventory")
    stream = StringIO()
    table = csv.DictWriter(stream, fieldnames=list(results[0]), lineterminator="\n")
    table.writeheader()
    table.writerows(results)
    raw = stream.getvalue().encode()
    if writing:
        (root / "runs.csv").write_bytes(raw)
        (root / "SHA256SUMS").write_bytes(checksum_text(root).encode())
    else:
        require((root / "runs.csv").read_bytes() == raw, "census table")
    result = results[-1]
    print("Five control pairs matched the direct CPU floods and path checks.")
    print(f"Full disk reported {result['reachable']:,} reached, maximum ({result['a']}, {result['b']}), "
          f"squared norm {result['norm_sq']}.")
    print("Static annulus passed the sample audit. Full weighted census checked on 512 samples only.")
    print(a.STATUS)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", required=True, type=Path, help="directory of the five CPU checkers")
    parser.add_argument("--ranks", required=True, type=Path, help="compiled release/check_ranks.cpp")
    parser.add_argument("--data", type=Path, default=a.HERE / "measurements")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--validate", type=Path, help="check a raw extraction without writing a package")
    group.add_argument("--collect", type=Path, help="validate a raw extraction and create fresh --data")
    parser.add_argument("--inputs", type=Path, help="original staged SHA256SUMS for validation or import")
    args = parser.parse_args()
    source = args.collect or args.validate
    if bool(source) != bool(args.inputs):
        parser.error("supply --inputs with --validate or --collect only")
    build, ranks = args.build.resolve(), args.ranks.resolve()
    checks = ("source32_check", "tile_sample_check", "span_cert_check", "postflight_check", "bz_exact_check")
    for tool in [ranks, *(build / name for name in checks)]:
        require(tool.is_file() and os.access(tool, os.X_OK), "missing local checker " + tool.name)
    if not source:
        check(args.data, build, ranks)
        return
    if args.collect:
        require(not args.data.exists() and not args.data.is_symlink(), "choose a fresh --data directory")
    with tempfile.TemporaryDirectory(dir=args.data.parent if args.collect else None) as tmp:
        stage = Path(tmp) / "measurements"
        stage.mkdir()
        receipt.collect(source, args.inputs, stage)
        check(stage, build, ranks, writing=True)
        if args.collect:
            stage.rename(args.data)


if __name__ == "__main__":
    main()
