#!/usr/bin/env python3
"""Check the December K32 census and the pairs with the ordinary scans."""
from __future__ import annotations

import argparse
import csv
from collections import Counter
import gzip
from io import StringIO
import json
import math
from pathlib import Path
import statistics
import sys
import tempfile

HERE = Path(__file__).resolve().parent
RELEASE = HERE.parent / "release"
SCANS = RELEASE / "measurements"
sys.dont_write_bytecode = True
sys.path.insert(0, str(RELEASE))
import verify as audit  # noqa: E402
from collect import FIELDS, PATHS, load, preserve, safe  # noqa: E402
from verify import (checksum_text, digest, equal, file_name, fingerprint,  # noqa: E402
                    parse, require, run, subset)

REVISION = "b44a78984a5035bac3587dbc26d32e0bb7a47005"
ORDINARY = "32a1c4f9b09a51d51e10989d65a7d2dde80d28ef"
GPU = "NVIDIA GeForce RTX 4090"
FULL = 2823061
CONTROLS = (478, 768, 2048, 8192)
TIMED = ("run1", "run2", "run3")
FULL_CASES = ("warmup", *TIMED)
CASES = {**{f"r{x}": x for x in CONTROLS}, **dict.fromkeys(FULL_CASES, FULL)}
MEASURED = "DIAGNOSTIC_NON_CLAIM"


def gather(src, base, name, radius):
    root = src / name
    profile, files = load(root / "profile.json"), {}
    ordinary = (root / "samples.tiles.jsonl").read_bytes()
    census = (root / "source32.json").read_bytes()
    m = load(root / "samples.manifest.json")
    result = load(root / "measurement.json")
    req = load(root / "request.json")
    p = {k: profile[k] for k in FIELDS}
    for k in PATHS:
        p["stats_v2"][k] = Path(p["stats_v2"][k]).name
    m["artifacts"]["tile_sample_path"] = "samples.tiles.jsonl"
    full = radius == FULL
    args = profile["command"]
    subset(req, source=REVISION, run=name, command=args)
    require(len(args) == len(set(i for i in args if i.startswith("--"))) +
            sum(not i.startswith("--") for i in args), "duplicate flags")
    for flag in ("--source32", "--exact-integer-bz", "--no-early-exit"):
        require(flag in args, "missing " + flag)
    flags = {"--k-sq": 32, "--r-inner": 101, "--r-outer": radius, "--chunk-size": 200000,
             "--region": "full-octant", "--telemetry": "audit", "--tile-sample-count": 512,
             "--sample-seed": m["seed"]}
    for flag, expected in flags.items():
        equal(args[args.index(flag) + 1], str(expected), flag)
    equal(Path(args[args.index("--source32-out")+1]).name, "source32.json", "census output")
    for label in ("campaign", "tile-sample", "boundary", "census", "postflight" if full else "span-cert"):
        process = load(root / (label + ".process.json"))
        subset(process, returncode=0)
        if label == "campaign":
            subset(process, command=args, elapsed=result["measured_wall"])
    subset(result, case=name, status=MEASURED, engine=p["timings_seconds"]["total"],
           census=parse(census)["summary"])
    payloads = ["measurement.json", "campaign.process.json", "source32.json",
                "samples.tiles.jsonl", "samples.manifest.json", "profile.json"]
    if full:
        payloads.extend(("report.json", "bundle.json"))
    else:
        payloads.append("span-cert.json")
    for key in payloads:
        files[key] = digest((root / key).read_bytes())
    preserve(base, census, "census")
    if not full:
        preserve(base, ordinary, "samples")
        preserve(base, (root / "span-cert.json").read_bytes(), "path")
    return dict(id="replay32-" + name if full else name, seed_decimal=str(m["seed"]),
                original_sha256=files, executable_sha256=req["executable"],
                external_wall_seconds=result["measured_wall"], disk_count=result["disk_count"],
                measurement=p, manifest=m, report=load(root / "report.json") if full else None)


def collect(src, dest):
    dest.mkdir(exist_ok=False)
    rows = [gather(src, dest, name, radius) for name, radius in CASES.items()]
    raw = (json.dumps(rows, indent=2, sort_keys=True, allow_nan=False) + "\n").encode()
    safe(raw)
    (dest / "records.json").write_bytes(raw)
    return rows


def payload(root, sha, kind):
    p = root / file_name(sha, kind)
    require(not p.is_symlink() and p.is_file(), "missing regular file " + p.name)
    data = gzip.decompress(p.read_bytes())
    equal(digest(data), sha, p.name)
    return data


def check_weights(sites, c, row, ro):
    equal(len(c["samples"]), len(sites), "weight count")
    have = set()
    for weight in c["samples"]:
        key = weight["i"], weight["j"]
        require(key not in have and key in sites, "weight location")
        have.add(key)
    audit.check_grid((32, 101, ro), [(row, sites)])


def canonical(obj):
    return (json.dumps(obj, indent=2, sort_keys=True, allow_nan=False) + "\n").encode()


def check_measurement(name, row, c):
    total = row["measurement"]["timings_seconds"]
    t = c["timings_seconds"]
    result = dict(case=name, census=c["summary"], disk_count=row["disk_count"],
                  engine=total["total"], measured_wall=row["external_wall_seconds"], status=MEASURED)
    equal(digest(canonical(result)), row["original_sha256"]["measurement.json"], "measurement bytes")
    for v in t.values():
        require(type(v) in (float, int) and math.isfinite(v) and 0 <= v <= total["total"], "census time")
    # Sample collection excludes --overlap-compositor. The device timer
    # for the extra pass is nested within the dispatch timer.
    require(t["device"] <= total["cuda_k1_k5"], "time outside CUDA dispatch")
    direct = sum(total[k] for k in ("grid", "compositor", "snapshot", "cuda_k1_k5"))
    require(direct + t["reducer"] + t["prefix"] <= total["total"] + 1e-8, "nonoverlapping timers")


def check_row(name, ro, row, ref, root, build, weights):
    large = ro == FULL
    p, m, hashes = row["measurement"], row["manifest"], row["original_sha256"]
    expected_name = "replay32-" + name if large else name
    equal(row["id"], expected_name, "case")
    fingerprint(row["executable_sha256"])
    files = {"campaign.process.json", "measurement.json", "profile.json", "samples.manifest.json",
             "samples.tiles.jsonl", "source32.json"}
    files.update({"bundle.json", "report.json"} if large else {"span-cert.json"})
    equal(sorted(hashes), sorted(files), "input inventory")
    for h in hashes.values():
        fingerprint(h)
    seed = ref["seed_decimal"] if large else "32"
    equal(row["seed_decimal"], seed, "seed")
    subset(p, schema_version=1, radii=dict(k_sq=32, r_inner=101, r_outer=ro, width=ro-101),
           region="full-octant", telemetry_level="audit", early_exit_taken=False,
           early_exit_enabled=False, overflow_counters=dict.fromkeys(audit.OVERFLOW, 0),
           host_tileop_counters=dict(emitted_overflow_bit_count=0),
           verdict="MOAT" if large else "SPANNING", bz=audit.expected_bz((32,101,ro)))
    subset(p["device"], name=GPU)
    subset(p["build"], commit=REVISION, cuda_arch="sm_89", identity=f"campaign_main_cuda:{REVISION}:sm_89")
    subset(p["chunk"], target_tiles=200000)
    const = audit.constants_hash(32, 101, ro)
    subset(p["hashes"], constants=const, constants_hash=const, mr_witness=audit.FJ64,
           mr_witness_hash=audit.FJ64, grid_hash_schema="tower_table_v1", grid_hash=p["hashes"]["grid"])
    count = p["tiles"]["active"]
    subset(p["tiles"], ingested=count, produced=count)
    n = min(512, count)
    subset(p["stats_v2"], sample_seed=int(seed), tile_samples_written=n, sample_target_count=512,
           telemetry_level="audit")
    subset(m, seed=int(seed), sample_count=n, k_sq=32, r_inner=101, r_outer=ro)
    duration = p["timings_seconds"]["total"]
    audit.check_clocks(p, row["external_wall_seconds"])
    if large:
        normal = ref["measurement"]
        subset(normal["build"], commit=ORDINARY)
        for meta, slab, pinned, jobs in [(normal, 16785, 168000000, 2923), (p, 16642, 245485152, 2936)]:
            subset(meta["device"], device_slab_tiles=slab, pinned_host_bytes=pinned)
            subset(meta["chunk"], app_batches=244, dispatcher_slabs=jobs)
        equal(hashes["samples.tiles.jsonl"], ref["original_sha256"]["samples.tiles.jsonl"],
              "ordinary and weighted tile reports")
        for field in ("radii", "tiles", "hashes", "stats_v2", "bz", "verdict"):
            equal(p[field], normal[field], "paired scans " + field)
        equal(m, ref["manifest"], "paired manifests")
        equal(row["report"], ref["report"], "paired postflight")
        equal(digest(canonical(row["report"])),
              hashes["report.json"], "postflight bytes")
        subset(row["report"], status="TILE_SAMPLE_AUDIT_PASS", errors=[])
    else:
        equal(row["report"], None, "positive control report")
        subset(p["device"], device_slab_tiles=count, pinned_host_bytes=168000000 + 3*1552*count)
        subset(p["chunk"], app_batches=1, dispatcher_slabs=1)
    samples = payload(SCANS if large else root, hashes["samples.tiles.jsonl"], "samples")
    census = payload(root, hashes["source32.json"], "census")
    c = parse(census)
    check_measurement(name, row, c)
    s = c["summary"]
    subset(s, tiles=count, inner_primes=59, meets_outer=not large)
    subset(c, status=MEASURED, prefix=dict(reached=693, collar=59, strict_inner=634))
    equal(s["source_primes"]+634, row["disk_count"], "disk census")
    if large:
        sites = audit.sample_map(samples, row)
        for w in c["samples"]:
            weights.setdefault((w["i"], w["j"]), []).append(w)
        audit.replay(row, samples, None, build)
    else:
        subset(m, schema_version=2, claim_id=f"k32-r101-w{ro-101}", region="full-octant",
               telemetry_level="audit", target_tile_samples=512,
               artifacts={"tile_sample_path": "samples.tiles.jsonl"})
        subset(m["sample_plan"], seed=32, emitted_count=n, target_count=512,
               rank_algorithm="tile-rank-v2", quotas=audit.QUOTAS)
        sites = set()
        for line in samples.splitlines():
            tile = parse(line)["tile"]
            i, j = tile["i"], tile["j"]
            sites.add((i, j))
        equal(len(sites), count, "every control tile")
    check_weights(sites, c, row, ro)
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        weights, tiles = tmp / "source32.json", tmp / "samples.tiles.jsonl"
        weights.write_bytes(census)
        tiles.write_bytes(samples)
        if not large:
            path = tmp / "span-cert.json"
            path.write_bytes(payload(root, hashes["span-cert.json"], "path"))
            span = parse(path.read_bytes())
            manifest = tmp / "samples.manifest.json"
            audit.pf.write_json(manifest, m)
            output = run([build / "tile_sample_check", "--manifest", manifest, "--samples", tiles])
            equal(output, f"tile sample check PASS: checked={n} manifest=checked", "tile reports")
            require(run([build / "span_cert_check", path]).startswith("span certificate PASS: points="),
                    "control path")
            subset(span, k_sq=32, r_inner=101, r_outer=ro)
        output = run([build / "source32_check", "--outer", str(ro), "--census", weights,
                      "--samples", tiles])
        subset(parse(output), status=MEASURED, checked_samples=n, prefix_checked=True,
               reported_summary=s, direct_shell_check=not large)
    elapsed = c["timings_seconds"]
    return dict(case=name, outer=ro, samples=n, tiles=count, in_disk=s["shell_primes"]+634,
                reachable=row["disk_count"], a=s["a"], b=s["b"], norm_sq=s["max_norm_sq"],
                outer_contact=s["meets_outer"], engine_s=duration, external_s=row["external_wall_seconds"],
                device_census_s=elapsed["device"], reducer_s=elapsed["reducer"], prefix_s=elapsed["prefix"],
                ordinary_engine_s=ref["measurement"]["timings_seconds"]["total"] if large else "")


def check(root, build, writing=False):
    if not writing:
        equal((root / "SHA256SUMS").read_text(), checksum_text(root), "census inventory")
    rows = load(root / "records.json")
    equal((SCANS / "SHA256SUMS").read_text(), checksum_text(SCANS), "ordinary inventory")
    paired = load(SCANS / "records.json")["replay32"]
    audit.check_attempt("replay32", paired)
    equal([r["id"] for r in paired["rows"]], ["replay32-"+n for n in FULL_CASES], "scan order")
    references = dict(zip(FULL_CASES, paired["rows"], strict=True))
    require(len({row["executable_sha256"] for row in rows}) == 1, "driver identity")
    results, weights = [], {}
    for (name, ro), row in zip(CASES.items(), rows, strict=True):
        ref = references.get(name)
        if ref:
            audit.check_record(ref, paired)
        data = check_row(name, ro, row, ref, root, build, weights)
        results.append(data)
        print(name, data["tiles"], "tiles,", data["samples"], "samples,",
              data["reachable"], "primes reached,", data["engine_s"], "seconds")
    for pos, items in weights.items():
        for sample in items[1:]:
            equal(sample, items[0], f"repeated weight at {pos}")
    histogram = Counter(map(len, weights.values()))
    equal(histogram, {1: 1700, 2: 20, 4: 77}, "distinct locations")
    print(f"All four scans together cover {len(weights)} distinct weighted reports.")
    timed = results[-3:]
    for result in results[-4:]:
        subset(result, in_disk=138994660740, reachable=103711268594, a=1879505, b=2106442,
               norm_sq=7969636944389, outer_contact=False, tiles=47772405)
    out = StringIO()
    writer = csv.DictWriter(out, fieldnames=results[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(results)
    if writing:
        (root / "runs.csv").write_bytes(out.getvalue().encode())
        (root / "SHA256SUMS").write_bytes(checksum_text(root).encode())
    else:
        equal((root / "runs.csv").read_bytes().hex(), out.getvalue().encode().hex(), "census table")
    med = statistics.median(x["engine_s"] for x in timed)
    plain = statistics.median(x["ordinary_engine_s"] for x in timed)
    print(f"Median seconds, census {med:.9f}, ordinary {plain:.9f}. Ratio {med/plain:.5f}.")
    # The two sizeof assertions live in campaign/tileop.h and campaign/source32.h.
    # Count every byte of each fixed-size report, including padding and empty slots.
    tiles = timed[0]["tiles"]
    shell = timed[0]["in_disk"] - 634
    for label, size in (("Ordinary", 256), ("With census", 256 + 1552)):
        payload = size * tiles
        print(f"{label} reports only, {payload} bytes, {8*payload/shell:.6f} bits per shell prime.")
    require(tiles*256*8 < shell < tiles*(256+1552)*8, "one bit per shell prime")
    print(f"About 80 hours / census median = {288000/med:.2f}. Historical comparison only.")
    print("Controls checked exhaustively. Full-disk census checked on samples only.")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--build", required=True, type=Path, help="directory of the five CPU checkers")
    ap.add_argument("--data", type=Path, default=HERE/"measurements")
    ap.add_argument("--collect", type=Path, help="input from the eight December measurements, requires fresh --data")
    args = ap.parse_args()
    if args.collect:
        collect(args.collect, args.data)
    check(args.data, args.build.resolve(), bool(args.collect))


if __name__ == "__main__":
    main()
