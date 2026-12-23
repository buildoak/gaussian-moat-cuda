# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Replay the December TileOp evidence on a CPU. No campaign, CUDA or network."""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import csv
import gzip
from hashlib import sha256
from io import StringIO
import json
import math
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
HISTORY = HERE.parent
ROOT = HISTORY.parents[1]
CAPTURE = ROOT / "tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/check_tile_capture.py"
sys.path.insert(0, str(HISTORY))
sys.path.insert(0, str(ROOT / "verification/postflight"))
import postflight_orchestrate as pf  # noqa: E402
from bz import check as boundary  # noqa: E402
from grid import constants_hash, reconstruct, towers  # noqa: E402
from replay import FJ64, check_tables, digest, geometry, require  # noqa: E402

OVERFLOW = ("k1_cand_overflow_count", "k4_prime_overflow_count", "k4_group_overflow_count",
            "k5_port_overflow_count")
BASE = {
    "k36-span": (36, 80000000, 80015782, "SPANNING"),
    "k36-moat": (36, 80000000, 80015790, "MOAT"),
    "k36-lower-moat": (36, 72739560, 72772328, "MOAT"),
    "k40-moat": (40, 855000001, 855262145, "MOAT"),
}
REPLAY32 = {
    "replay32-" + name: (32, 101, 2823061, "MOAT") for name in ("warmup", "run1", "run2", "run3")
}
QUOTAS = dict(geo_I=85, geo_O=85, axis=85, diagonal=85, high_pressure=85, deterministic_random=87)


def unique(items):
    result = dict(items)
    require(len(items) == len(result), "duplicate key in JSON")
    return result


def parse(data):
    return json.loads(data, object_pairs_hook=unique)


def equal(actual, expected, label):
    # In particular, reject booleans or floats standing in for integer counters.
    require(json.dumps(actual, sort_keys=True, allow_nan=False) ==
            json.dumps(expected, sort_keys=True, allow_nan=False), f"{label} mismatch")


def subset(obj, **expected):
    equal({key: obj[key] for key in expected}, expected, " / ".join(expected))


def fingerprint(value):
    require(isinstance(value, str) and re.fullmatch("[0-9a-f]{64}", value), "invalid SHA-256")
    return value


def file_name(key, kind):
    return f"{fingerprint(key)}.{kind}.gz"


def checksum_text(folder):
    files = []
    for path in sorted(folder.iterdir()):
        require(path.is_file() and not path.is_symlink(), "expected only regular data files")
        if path.name != "SHA256SUMS":
            files.append(f"{digest(path.read_bytes())}  {path.name}\n")
    return "".join(files)


def compact_table(attempts):
    out = StringIO()
    writer = None
    for name, attempt in attempts.items():
        for row in attempt["rows"]:
            p = row["measurement"]
            times = p["timings_seconds"]
            fields = dict(
                run=name, row=row["id"], **p["radii"], verdict=p["verdict"],
                grade=row["report"]["status"], points=row["report"]["detail"].get("span_certificate_points", ""),
                sampler=sampler(row), sample_seed=row["seed_decimal"], samples=p["stats_v2"]["tile_samples_written"],
                **p["tiles"], early_exit=int(p["early_exit_taken"]), chunk=p["chunk"]["target_tiles"],
                external_s=row["external_wall_seconds"], engine_s=times["total"], dispatch_s=times["cuda_k1_k5"],
                composition_s=times["compositor"], uf_s=p["cuda_stage_timings_seconds"]["uf"],
                peak_group_rss_bytes=row["peak_group_rss_bytes"], gpu=attempt["gpu"], commit=attempt["commit"],
                profile_sha256=row["original_sha256"]["profile.json"],
                samples_sha256=row["original_sha256"]["samples.tiles.jsonl"],
                path_sha256=row["original_sha256"].get("span-cert.json", ""))
            if writer is None:
                writer = csv.DictWriter(out, list(fields), lineterminator="\n")
                writer.writeheader()
            writer.writerow(fields)
    return out.getvalue().encode()


def historical_samples():
    """Yield one copy of each of the 21 older manifested selections."""
    hashes = {name: value for value, name in
              (line.split("  ") for line in (HISTORY / "SHA256SUMS").read_text().splitlines())}

    def read(name):
        data = (HISTORY / name).read_bytes()
        require(digest(data) == hashes[name], f"historical hash mismatch in {name}")
        return data

    groups = {r["assets"]["sample_set"]: r for r in parse(read("records.json")) if "sample_set" in r["assets"]}
    require(len(groups) == 21, "historical sample inventory")
    for name, r in sorted(groups.items()):
        m = parse(read(f"samples/{name}.manifest.json"))
        raw = gzip.decompress(read(f"samples/{name}.jsonl.gz"))
        require(digest(raw) == r["source_sha256"]["tile_samples"], "historical sample identity")
        yield dict(manifest=m, measurement=r, seed_decimal=str(m["seed"]), id=name), raw


def coverage_table(folder, attempts, ranks=None):
    """One row per stratum. A column is a group of tiles with the same i."""
    out = StringIO()
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(["run", "row", "sampler", "sample_class", "locations", "distinct_columns",
                     "first_column", "last_column", "campaign_columns"])
    def append(name, row, raw):
        columns = defaultdict(list)
        for line in raw.splitlines():
            sample = parse(line)
            columns[sample["sample_class"]].append(sample["tile"]["i"])
        for label, pos in columns.items():
            writer.writerow([name, row["id"], sampler(row), label, len(pos), len(set(pos)), min(pos), max(pos),
                             row["measurement"]["tiles"]["columns_ingested"]])

    for row, raw in historical_samples():
        append("historical", row, raw)
        if ranks:
            check_ranks(ranks, row, raw)
    for name, attempt in attempts.items():
        for row in attempt["rows"]:
            key = row["original_sha256"]["samples.tiles.jsonl"]
            append(name, row, gzip.decompress((folder / file_name(key, "samples")).read_bytes()))
    return out.getvalue().encode()


def expected_bz(key):
    # Regenerate both intervals from integer sections. Fail on any unresolved norm.
    checked = boundary(*key)
    result = dict(method="exact-integer-bz", checked=True, clean=True, override_used=False,
                  bad_norm_count=0)
    for side in ("I", "O"):
        values = [entry["norm"] for entry in checked[f"BZ_{side}"]]
        result[f"bz_{side.lower()}_candidates"] = values
        result[f"bz_{side.lower()}_candidate_count"] = len(values)
    if key[0] == 36:
        result["sqrt_k"] = 6
    return result


def check_clocks(p, elapsed):
    """Bounds for the recorded runs. Sampling and --overlap-compositor are exclusive."""
    times, events = p["timings_seconds"], p["cuda_stage_timings_seconds"]
    host = ("compositor", "cuda_k1_k5", "grid", "snapshot")
    equal(sorted(times), sorted((*host, "total")), "host clocks")
    equal(sorted(events), sorted(("compact", "d2h", "face_encode", "face_sort_pack", "h2d",
                                  "k1_sieve", "mr", "overflow_summary", "uf")), "device clocks")
    for n in [elapsed, *times.values(), *events.values()]:
        require(type(n) in (float, int) and n >= 0 and math.isfinite(n), "invalid clock")
    require(0 < times["total"] <= elapsed, "engine time outside measured process")
    require(sum(times[k] for k in host) <= times["total"] + 1e-8, "nonoverlapping host times")
    # CUDA event timers may overlap across streams. Do not add them.
    require(max(events.values()) <= times["cuda_k1_k5"], "CUDA stage longer than dispatch")


def check_record(row, attempt):
    name = row["id"]
    bundle = attempt["bundle"]
    cases = {"replay32": REPLAY32}
    k, ri, ro, expected = cases.get(bundle, BASE)[name]
    key = k, ri, ro
    require(bundle in cases or bundle == f"k{k}", "wrong experiment")
    p = row["measurement"]
    verdict = p["verdict"]
    require(verdict in ("SPANNING", "MOAT") and expected in (None, verdict), f"{name} verdict")
    positive = verdict == "SPANNING"
    domain = "tileop-paper-20261217" + (f"-{bundle}" if bundle in cases else "")
    seed = int.from_bytes(sha256(f"{domain}:{name}:{k}:{ri}:{ro}".encode()).digest()[:8], "big")
    require(str(seed) == row["seed_decimal"], "seed mismatch")
    radii = dict(k_sq=k, r_inner=ri, r_outer=ro, width=ro-ri)
    subset(p, schema_version=1, radii=radii, region="full-octant", telemetry_level="audit",
           early_exit_enabled=False, early_exit_taken=False, bz=expected_bz(key),
           overflow_counters=dict.fromkeys(OVERFLOW, 0), host_tileop_counters={"emitted_overflow_bit_count": 0})
    subset(p["build"], commit=attempt["commit"], cuda_arch=attempt["arch"],
           identity=f"campaign_main_cuda:{attempt['commit']}:{attempt['arch']}")
    subset(p["device"], name=attempt["gpu"])
    subset(p["chunk"], target_tiles=200000)
    h = p["hashes"]
    c = constants_hash(*key)
    subset(h, constants=c, constants_hash=c, mr_witness=FJ64, mr_witness_hash=FJ64,
           grid_hash_schema="tower_table_v1", grid_hash=fingerprint(h["grid"]))
    count = p["tiles"]["active"]
    require(type(count) is int and count > 0, "bad active tile count")
    subset(p["tiles"], produced=count, ingested=count)
    check_clocks(p, row["external_wall_seconds"])
    peak = row["peak_group_rss_bytes"]
    require(type(peak) is int and peak > 0, "invalid timing or memory")
    stats = p["stats_v2"]
    subset(stats, sample_seed=seed, sample_target_count=512, tile_samples_written=512, telemetry_level="audit")
    for field in ("group_counts", "max_face_port_counts", "total_port_counts"):
        record = stats["distributions"][field]
        subset(record, sample_count=count, total_count=count)
        buckets = record["buckets"]
        require(all(type(b["count"]) is int and b["count"] >= 0 for b in buckets), "bucket counts")
        require(sum(b["count"] for b in buckets) == count, "incomplete distribution")
        values = [b["value"] for b in buckets if b["count"]]
        subset(record, observed_min=min(values), observed_max=max(values))
    report = row["report"]
    if bundle in ("replay32", "k40"):
        require(sampler(row) == "tile-rank-v2", "unexpected sampler in current experiment")
    subset(report, errors=[], status="SPAN_PROOF_PASS" if positive else "TILE_SAMPLE_AUDIT_PASS")
    subset(report["detail"], sample_audit="PASS", sample_audit_checked=True, run_contract="PASS",
           verdict=verdict, span_proof="PASS" if positive else "NOT_PRESENT")
    original = row["original_sha256"]
    for hval in original.values():
        fingerprint(hval)
    require(("span-cert.json" in original) == positive, "wrong certificate presence")
    require(any("binding missing" in x for x in report["warnings"]) == positive, "binding warning")
    saved_report = (json.dumps(report, sort_keys=True, indent=2) + "\n").encode()
    require(digest(saved_report) == original["report.json"], "archived postflight report hash")
    return key


def packet(tileop):
    # These JSON records contain bytes 0..228. Bytes 229..255 are reserved.
    values = []
    for field, size in (("n", 4), ("face_groups", 192), ("inner_flags", 16), ("outer_flags", 16)):
        a = tileop[field]
        require(isinstance(a, list) and len(a) == size, f"bad {field} shape")
        values.extend(a)
    values.append(tileop["tile_flags"])
    require(all(type(n) is int and 0 <= n < 256 for n in values), "invalid TileOp byte")
    require(not (values[-1] & 1), "overflow bit in tile sample")
    return bytes(values)


def sampler(row):
    # The first version predates the explicit rank_algorithm field.
    name = row["manifest"]["sample_plan"].get("rank_algorithm", "v1")
    require(name in ("v1", "tile-rank-v2"), f"unsupported rank algorithm {name}")
    return name


def mix(x):
    x = ((x ^ (x >> 30)) * 0xbf58476d1ce4e5b9) % (1 << 64)
    x = ((x ^ (x >> 27)) * 0x94d049bb133111eb) % (1 << 64)
    return x ^ (x >> 31)


def sample_rank(version, seed, kind, i, j, inner, outer, score):
    """Order within each saved class. Unseen candidates are not reconstructed."""
    golden = 0x9e3779b97f4a7c15
    number = list(QUOTAS).index(kind)
    if version == "v1":
        rank = golden
        for v in (seed, number, i, j, inner, outer):
            rank ^= (v + golden + (rank << 6) + (rank >> 2)) % (1 << 64)
    else:
        salt = mix(mix(mix(seed ^ number) ^ inner) ^ outer)
        rank = mix(salt ^ ((i << 32) | j))
    return number, -score if kind == "high_pressure" else 0, rank, i, j


def sample_map(raw, row):
    p, m = row["measurement"], row["manifest"]
    k, ri, ro = geometry(p["radii"])
    common = dict(**p["radii"], claim_id=f"k{k}-r{ri}-w{ro-ri}", region="full-octant",
                  telemetry_level="audit", schema_version=2)
    seed = int(row["seed_decimal"])
    version = sampler(row)
    subset(m, **common, seed=seed, sample_count=512, target_tile_samples=512,
           artifacts={"tile_sample_path": "samples.tiles.jsonl"})
    plan = m["sample_plan"]
    subset(plan, seed=seed, emitted_count=512, target_count=512, classes=list(QUOTAS), quotas=QUOTAS)
    subset(plan["population_counts"], deterministic_random=p["tiles"]["active"],
           geo_I=p["stats_v2"]["geo_i_tiles"], geo_O=p["stats_v2"]["geo_o_tiles"])
    if (k, ri, ro) == (32, 101, 2823061):
        # 103i is an inner-collar prime. Every such prime has both coordinates
        # below 107, so none reaches the halo of a second tile.
        subset(plan["population_counts"], geo_I=1)
        subset(m["population_exhaustion"]["geo_I"], population=1, population_exhausted=True)
        equal(m["class_counts"], {**QUOTAS, "geo_I": 1, "deterministic_random": 171}, "K32 allocation")
    counts = Counter(dict.fromkeys(QUOTAS, 0))
    samples = {}
    previous = ()
    for line in raw.splitlines():
        sample = parse(line)
        subset(sample, **common)
        subset(sample["sample_plan"], seed=seed, target_count=512, quotas=plan["quotas"])
        require(sample["sample_plan"].get("rank_algorithm", "v1") == version, "rank algorithm changed")
        t = sample["tile"]
        i, j = t["i"], t["j"]
        require(type(i) is int and type(j) is int and i >= 0 and j >= 0, "bad tile index")
        subset(t, a_lo=256*i, b_lo=256*j)
        require((i, j) not in samples, "duplicate tile in sample")
        data = packet(sample["tileop"])
        samples[i, j] = data
        kind = sample["sample_class"]
        if (k, ri, ro) == (32, 101, 2823061):
            require((kind == "geo_I") == ((i, j) == (0, 0)), "K32 inner tile")
        score = sum(data[:4]) + sum(x != 0 for x in data[4:228])
        equal(score, sample["pressure"]["score"], "tile pressure")
        eligible = dict(geo_I=any(data[196:212]), geo_O=any(data[212:228]), axis=i == 0,
                        diagonal=i == j, high_pressure=score > 0, deterministic_random=True)
        require(eligible[kind], f"sample outside its class {kind}")
        rank = sample_rank(version, seed, kind, i, j, ri, ro, score)
        require(rank > previous, "sample rank order")
        previous = rank
        counts[kind] += 1
    require(len(samples) == 512, "sample count")
    equal(dict(counts), m["class_counts"], "class counts")
    equal(dict(counts), plan["sample_class_counts"], "plan classes")
    for choice, (kind, quota) in zip(m["selection"], QUOTAS.items(), strict=True):
        count = counts[kind]
        population = plan["population_counts"][kind]
        require(count <= population and (count >= quota or count == population), "unmet quota")
        subset(plan["quota_status"][kind], emitted=count, population=population, quota=quota,
               population_exhausted=count < quota)
        subset(m["population_exhaustion"][kind], population=population, population_exhausted=count < quota)
        subset(choice, **{"class": kind}, target_count=quota, population_exhausted=count < quota)
    return samples


def check_grid(key, group):
    offsets, hashes = reconstruct(*key)
    columns = len(offsets)-1
    want = set()
    for row, samples in group:
        p = row["measurement"]
        subset(p["tiles"], active=offsets[-1], columns_ingested=columns)
        subset(p["hashes"], grid=hashes["tower_table_v1"])
        want.update(i for i, _ in samples)
        want.update(t["tile_i"] for t in p["stats_v2"]["high_pressure"])
    selected = {}
    diagonal = 0
    for i, (lo, hi) in enumerate(towers(key[1], key[2])):
        diagonal += lo <= i <= hi
        if i in want:
            selected[i] = lo, hi
    for row, samples in group:
        subset(row["manifest"]["sample_plan"]["population_counts"], diagonal=diagonal, axis=offsets[1])
        for i, j in samples:
            lo, hi = selected[i]
            require(lo <= j <= hi, "inactive sample tile")
        for t in row["measurement"]["stats_v2"]["high_pressure"]:
            i, j = t["tile_i"], t["tile_j"]
            lo, hi = selected[i]
            require(lo <= j <= hi and offsets[i] + j - lo == t["tile_index"], "pressure tile index")
    print(f"  K={key[0]}  {key[1]:,} → {key[2]:,}   {columns:,} columns   {offsets[-1]:,} tiles")


def run(args, stdin=None):
    proc = subprocess.run(args, input=stdin, text=True, capture_output=True, check=False)
    require(proc.returncode == 0, f"{Path(args[0]).name} failed\n{proc.stdout}\n{proc.stderr}")
    return proc.stdout.strip()


def check_ranks(binary, row, samples):
    p = row["measurement"]
    _, ri, ro = geometry(p["radii"])
    version = 1 if sampler(row) == "v1" else 2
    header = (version, ri, ro, row["seed_decimal"], p["tiles"]["columns_ingested"], p["tiles"]["active"])
    lines = [" ".join(map(str, header))]
    for line in samples.splitlines():
        item = parse(line)
        t = item["tile"]
        lines.append(f"{list(QUOTAS).index(item['sample_class'])} {t['i']} {t['j']}")
    require(run([binary], "\n".join(lines) + "\n") == "Rank check passed", "full grid rank selection")


def replay(row, samples, path, build):
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        m, s, cert = t / "samples.manifest.json", t / "samples.tiles.jsonl", None
        manifest = row["manifest"]
        pf.write_json(m, manifest)
        s.write_bytes(samples)
        out = run([build / "tile_sample_check", "--manifest", m, "--samples", s])
        require(out == "tile sample check PASS: checked=512 manifest=checked", "CPU sample result")
        if path:
            cert = t / "span-cert.json"
            cert.write_bytes(path)
            n = row["report"]["detail"]["span_certificate_points"]
            require(run([build / "span_cert_check", cert]) == f"span certificate PASS: points={n}",
                    "CPU coordinate path result")
        p = row["measurement"]
        k, ri, ro = geometry(p["radii"])
        lines = run([build / "bz_exact_check", "--k-sq", str(k), "--r-inner", str(ri),
                     "--r-outer", str(ro)]).splitlines()
        for side in ("I", "O"):
            values = p["bz"][f"bz_{side.lower()}_candidates"]
            text = ",".join(map(str, values))
            require(f"BZ_{side}: candidate_count={len(values)} candidates=[{text}]" in lines,
                    "native BZ disagreement")
        require(lines[-1] == "PASS: no Gaussian-prime norms found in BZ_I union BZ_O", "native BZ")
        # Build a NEW postflight bundle from the projection and local files.
        # The archive's report is used only for comparison after verification.
        profile, bundle, report = t / "profile.json", t / "bundle.json", t / "report.json"
        pf.write_json(profile, p)
        shape = pf.build_row(p, profile, "audit", "audit", bool(cert))
        pf.write_json(bundle, pf.build_bundle(profile, p, shape, None, m, s, cert, None,
                                              {"returncode": 0}))
        run([build / "postflight_check", bundle, "--report", report])
        equal(parse(report.read_bytes()), row["report"], "postflight report and warnings")


def check_capture(attempt, raw):
    doc = parse(raw)
    subset(doc, commit=attempt["commit"], cuda_arch=attempt["arch"].removeprefix("sm_"))
    require(len(doc["tiles"]) == 7, "seven tile fixtures required")
    for t in doc["tiles"]:
        subset(t, device=attempt["gpu"])
    with tempfile.TemporaryDirectory() as td:
        path = Path(td) / "capture.json"
        path.write_bytes(raw)
        report = parse(run([sys.executable, "-B", CAPTURE, path, "--commit", attempt["commit"]]))
    subset(report, status="DIAGNOSTIC_TILE_COMPARISON_PASS", capture_sha256=digest(raw),
           device=attempt["gpu"], commit=attempt["commit"])
    return [{k: v for k, v in t.items() if k != "device"} for t in doc["tiles"]]


def compare_historical(by_key):
    for (k, ri, ro), group in by_key.items():
        stem = f"k{k}-r{ri}-w{ro-ri}"
        hist = HISTORY / "samples" / f"{stem}.jsonl.gz"
        if not hist.exists():
            continue
        previous = {}
        for line in gzip.decompress(hist.read_bytes()).splitlines():
            sample = parse(line)
            require(geometry(sample) == (k, ri, ro), "historical sample geometry")
            t = sample["tile"]
            previous[t["i"], t["j"]] = packet(sample["tileop"])
        require(len(previous) == 512, "historical sample count")
        current = {}
        for _, observations in group:
            current.update(observations)
        common = previous.keys() & current.keys()
        require(all(previous[t] == current[t] for t in common), "historical common tile disagreement")
        print(f"  {stem} shares {len(common)} of {len(current)} locations with the historical sample.")


RUNS = {"baseline":"k36", "corrected":"k36", "spread":"k36", "a100":"k36",
        "replay32":"replay32", "k40":"k40"}


def check_attempt(label, attempt):
    bundle = RUNS[label]
    names = [r["id"] for r in attempt["rows"]]
    expected = list(REPLAY32) if bundle == "replay32" else [k for k in BASE if k.startswith(bundle + "-")]
    equal(names, expected, "selected geometries")
    subset(attempt, bundle=bundle, planned=names, skipped_after_moat=[])
    require("unfinished" not in attempt, "incomplete run")


def verify(folder, build=None, ranks=None):
    require((folder / "SHA256SUMS").read_bytes() == checksum_text(folder).encode(), "data checksum mismatch")
    attempts = parse((folder / "records.json").read_bytes())
    require(attempts and (folder / "runs.csv").read_bytes() == compact_table(attempts), "index disagrees")
    check_tables(ROOT)
    used = {"records.json", "runs.csv", "coverage.csv", "SHA256SUMS"}
    equal(sorted(attempts), sorted(RUNS), "selected runs")
    by_key = defaultdict(list)
    repeated = {}
    outcomes = defaultdict(dict)
    captures = []
    paths = set()
    reports = Counter()

    def payload(key, kind):
        filename = file_name(key, kind)
        used.add(filename)
        data = gzip.decompress((folder / filename).read_bytes())
        require(digest(data) == key, f"{filename} original bytes mismatch")
        return data

    for label, attempt in attempts.items():
        require(re.fullmatch("[0-9a-f]{40}", attempt["commit"]), "source SHA")
        require(attempt["rows"], "empty attempt")
        for value in attempt["binaries_sha256"].values():
            fingerprint(value)
        fingerprint(attempt["original_manifest_sha256"])
        require(len({t["name"] for t in attempt["tests"]}) == len(attempt["tests"]) == 13 and
                all(t["returncode"] == 0 for t in attempt["tests"]),
                "expected 13 completed test processes")
        check_attempt(label, attempt)
        if attempt["bundle"] == "k36":
            captures.append(check_capture(attempt, payload(attempt["capture_sha256"], "capture")))
            equal(captures[-1], captures[0], "diagnostic fixtures across builds")
        for row in attempt["rows"]:
            key = check_record(row, attempt)
            name = f"{label}/{row['id']}"
            originals = row["original_sha256"]
            samples = payload(originals["samples.tiles.jsonl"], "samples")
            observations = sample_map(samples, row)
            p = row["measurement"]
            path = None
            require("spanning_trace" not in row and "detector" not in row, "unexpected trace")
            if p["verdict"] == "SPANNING":
                path = payload(originals["span-cert.json"], "path")
                cert = parse(path)
                subset(cert, schema_version=1, k_sq=key[0], r_inner=key[1], r_outer=key[2], region="full-octant")
                equal(len(cert["path"]), row["report"]["detail"]["span_certificate_points"], "path length")
                if key == BASE["k36-span"][:3]:
                    require(path == (HISTORY / "witnesses/k36-r80000000-w15782.json").read_bytes(),
                            "historical calibration path differed")
                paths.add(digest(path))
            if build:
                replay(row, samples, path, build)
            by_key[key].append((row, observations))
            signature = (*key, row["seed_decimal"], sampler(row))
            if signature in repeated:
                old, old_tiles, old_path = repeated[signature]
                require(list(observations.items()) == list(old_tiles.items()), "tile indices or bytes changed")
                require(samples == old and path == old_path, "repeated sample or coordinate bytes changed")
                print(f"  {name} matches all 512 indices, report bytes and any coordinate path.")
            elif ranks:
                check_ranks(ranks, row, samples)
            repeated[signature] = samples, observations, path
            k, ri, ro = key
            verdict = outcomes[k, ri].setdefault(ro, p["verdict"])
            require(p["verdict"] == verdict, f"conflicting verdict for {key}")
            reports[row["report"]["status"]] += 1
            print(f"{name}  {row['report']['status']}  {p['tiles']['active']:,} tiles", flush=True)

    require({p.name for p in folder.iterdir()} == used, "unused data file")
    require((folder / "coverage.csv").read_bytes() == coverage_table(folder, attempts, ranks), "coverage table")
    for outer in outcomes.values():
        negatives = [r for r, v in outer.items() if v == "MOAT"]
        positives = [r for r, v in outer.items() if v == "SPANNING"]
        require(not negatives or not positives or max(positives) < min(negatives),
                "crossing after a narrower negative")
    for key, group in by_key.items():
        check_grid(key, group)
        combined = {}
        selections = set()
        initial_stats = None
        for row, reports_by_tile in group:
            if row["id"] in BASE and sampler(row) == "v1":
                stats = row["measurement"]["stats_v2"]
                initial_stats = initial_stats or stats
                equal(stats, initial_stats, "before and after synchronization telemetry")
            signature = (sampler(row), row["seed_decimal"])
            if signature in selections:
                continue
            if combined:
                common = combined.keys() & reports_by_tile.keys()
                require(all(combined[t] == reports_by_tile[t] for t in common), "common tiles across ranks")
                print(f"    {row['id']} agrees at {len(common)} common locations and adds {512-len(common)}.")
            combined.update(reports_by_tile)
            selections.add(signature)
        if len(selections) > 1:
            print(f"    {len(combined):,} distinct locations in {len(selections)} selections.")
    compare_historical(by_key)
    print(f"Runs {sum(reports.values())}, geometries {len(by_key)}, distinct paths {len(paths)}, "
          f"sample sets {len(repeated)}, seven-tile captures {len(captures)}.")
    if build:
        print("CPU path, sample, boundary and postflight checks passed. Negative results remain sampled audits.")
        if ranks:
            print("Recomputed axis, diagonal and deterministic_random selection, including 21 historical grids.")
    else:
        print("Inventory only. Native path, sample, boundary and postflight checks skipped.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--folder", type=Path, default=HERE / "measurements")
    parser.add_argument("--ranks", type=Path, help="optional executable compiled from check_ranks.cpp")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--build", type=Path, help="CMake build directory for verification")
    mode.add_argument("--inventory", action="store_true", help="skip all C++ verification")
    args = parser.parse_args()
    if args.ranks and args.inventory:
        parser.error("--ranks requires --build")
    verify(args.folder, args.build, args.ranks)


if __name__ == "__main__":
    main()
