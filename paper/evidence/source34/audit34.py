"""Independent grid, telemetry, sample-selection and CPU checks for the K=34 census."""
from __future__ import annotations

from collections import Counter
from functools import lru_cache
import math
from math import isqrt
from pathlib import Path
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "release"))
import verify as audit  # noqa: E402
from collect import FIELDS  # noqa: E402
from repeats import prime  # noqa: E402
from verify import QUOTAS, equal, parse, require, run, subset  # noqa: E402

REVISION = "fffa7205e772e96de3b5de747430bbe6aed4629a"
ARCH = {"NVIDIA GeForce RTX 4090": "sm_89", "NVIDIA GeForce RTX 5090": "sm_120"}
STATUS = "DIAGNOSTIC_NON_CLAIM"
FULL = 24_289_458
SEED = 4_342_401_204_238_741_835
CONTROLS = (478, 768, 2048, 8192, 11319)
CASES = [(mode, f"r{r}", r) for r in CONTROLS for mode in ("serial", "overlap")]
CASES.append(("overlap", "run1", FULL))
VERSION = "tile-rank-v2"
SAMPLES = "samples.tiles.jsonl"
MANIFEST = "samples.manifest.json"
CENSUS = "source34.json"
PATH = "span-cert.json"


def seed(ro):
    return SEED if ro == FULL else 34


def chunk_size(mode, ro):
    return 16 if mode == "overlap" and ro != FULL else 200_000


@lru_cache(maxsize=None)
def grid(ro):
    offsets, hashes = audit.reconstruct(34, 101, ro)
    columns = list(audit.towers(101, ro))
    if ro == FULL:
        equal([len(columns), offsets[-1]], [67_091, 3_535_361_206], "full dimensions")
    return offsets, columns, hashes["tower_table_v1"]


def batch_ends(mode, ro):
    """Yield the cumulative tile and column counts after each whole-column batch."""
    offsets, _, _ = grid(ro)
    limit = chunk_size(mode, ro)
    start = 0
    for i in range(1, len(offsets)):
        if offsets[i-1] > start and offsets[i] - start > limit:
            start = offsets[i-1]
            yield start, i-1
    yield offsets[-1], len(offsets)-1


def dispatch(mode, ro, gpu):
    """Oversized columns split at the dispatcher, independently of the slab budget."""
    limit = chunk_size(mode, ro)
    ends = [0] + [tiles for tiles, _ in batch_ends(mode, ro)]
    batches = [b - a for a, b in zip(ends, ends[1:])]
    over = [max(n - limit, 0) for n in batches]
    # host_driver.cpp, K=34. The budget is 8.5 GiB with three ring slots.
    # The bitmap has 267 rows of nine words. The prefix has one more row.
    bitmap = 267 * 9 * 4
    phase1 = 24 + 4 * 16384 + 3 * 4 + bitmap
    shared = (2 * 268 + 8192 * (4 + 2 + 1 + 2) + 4 + 2 + 1 + 256
              + 4 * 8192 * (2 + 2 + 8) + 4 * (2 + 2))
    phase2 = 24 + bitmap + 4 + shared + 256 + 1552
    pooled = phase1 + shared + 4 * 8 + 3 * (256 + 1552)
    slab = min((8704 << 20) // pooled, limit, max(batches))
    chunks = [min(limit, n-i) for n in batches for i in range(0, n, limit)]
    profile = dict(target_tiles=limit, app_batches=len(batches), dispatcher_chunks=len(chunks),
                   dispatcher_slabs=sum((n + slab - 1) // slab for n in chunks),
                   max_overshoot_tiles=max(over), total_overshoot_tiles=sum(over))
    device = dict(name=gpu, stream_count=3, host_chunk_tiles=limit, device_slab_tiles=slab,
                  pinned_host_bytes=3 * (280 * limit + 1552 * slab),
                  phase1_peak_bytes=phase1 * slab, phase2_peak_bytes=phase2 * slab)
    return profile, device


def ceil_sqrt(n):
    return 0 if n <= 0 else isqrt(n - 1) + 1


@lru_cache(maxsize=None)
def outer_tiles(ro):
    """A tile has an outer mark iff its closed five-unit halo contains a collar prime.

    Only the last few rows of each column can qualify. Intersect their boxes with
    the outer band by integer sections and stop at the first prime per box.
    """
    top = ro * ro
    low = top + 34 - isqrt(136 * top)
    last_x = isqrt(top // 2)

    def has_prime(x0, x1, y0, y1):
        for x in range(max(0, x0, ceil_sqrt(low - y1*y1)), x1+1):
            lo = max(x, y0, ceil_sqrt(low - x*x))
            hi = min(y1, isqrt(top - x*x))
            for y in range(lo, hi+1):
                if x:
                    if (x + y) % 2 and prime(x*x + y*y):
                        return True
                elif y % 4 == 3 and prime(y):
                    return True
        return False

    result = set()
    for i, (lo, hi) in enumerate(grid(ro)[1]):
        left = 256 * i
        right = min(last_x, left + 261)
        for j in range(hi, lo-1, -1):
            end = 256*j + 261
            if right*right + end*end < low:
                break
            if has_prime(left - 5, right, 256*j - 5, end):
                result.add((i, j))
    return result


def clock(n):
    require(type(n) in (float, int) and math.isfinite(n) and n >= 0, "invalid duration")
    return n


def clocks(mode, profile, census, elapsed):
    host = profile["timings_seconds"]
    stages = profile["cuda_stage_timings_seconds"]
    extra = census["timings_seconds"]
    equal(sorted(host), ["compositor", "cuda_k1_k5", "grid", "snapshot", "total"], "engine clocks")
    equal(sorted(stages), ["compact", "d2h", "face_encode", "face_sort_pack", "h2d", "k1_sieve",
                           "mr", "overflow_summary", "uf"], "CUDA clocks")
    equal(sorted(extra), ["device", "prefix", "reducer"], "weighted clocks")
    for value in [*host.values(), *stages.values(), *extra.values(), elapsed]:
        clock(value)
    require(host["snapshot"] == 0 and 0 < host["total"] <= elapsed, "engine / process time")
    cuda = host["cuda_k1_k5"]
    require(0 < cuda and max(*stages.values(), extra["device"]) <= cuda, "CUDA stage outside dispatch")
    # CUDA events on different streams can overlap. The prefix precedes the
    # sweep and the weighted reducer runs on the same thread as the compositor.
    cpu = host["compositor"] + extra["reducer"]
    active = max(cuda, cpu) if mode == "overlap" else cuda + cpu
    require(host["grid"] + extra["prefix"] + active <= host["total"] + 1e-8, "engine clock bound")
    if profile["radii"]["r_outer"] == FULL:
        require(host["total"] < 86400 and min(extra.values()) > 0, "full census clock bound")


def check_profile(mode, ro, p, gpu):
    offsets, cols, grid_hash = grid(ro)
    n = offsets[-1]
    full = ro == FULL
    const = audit.constants_hash(34, 101, ro)
    arch = ARCH[gpu]
    batch, device = dispatch(mode, ro, gpu)
    fields = [*FIELDS, "artifacts", "command", "snapshot_enabled", "overflow_diagnostics"]
    if not full:
        fields.append("spanning_trace")
    equal(sorted(p), sorted(fields), "profile fields")
    paths = dict(sample_manifest_path=MANIFEST, tile_sample_path=SAMPLES,
                 span_cert_path="" if full else PATH)
    expected = dict(
        schema_version=1, radii=dict(k_sq=34, r_inner=101, r_outer=ro, width=ro-101),
        region="full-octant", telemetry_level="audit", snapshot_enabled=False, artifacts=paths,
        early_exit_enabled=False, early_exit_taken=False, overflow_diagnostics=[],
        overflow_counters=dict.fromkeys(audit.OVERFLOW, 0),
        host_tileop_counters=dict(emitted_overflow_bit_count=0),
        verdict="MOAT" if full else "SPANNING", bz=audit.expected_bz((34, 101, ro)),
        build=dict(commit=REVISION, cuda_arch=arch, identity=f"campaign_main_cuda:{REVISION}:{arch}"),
        tiles=dict(active=n, produced=n, ingested=n, columns_ingested=len(cols)),
        hashes=dict(constants=const, constants_hash=const, mr_witness=audit.FJ64,
                    mr_witness_hash=audit.FJ64, grid_hash_schema="tower_table_v1",
                    grid=grid_hash, grid_hash=grid_hash), device=device, chunk=batch)
    for key, value in expected.items():
        equal(p[key], value, "profile " + key)
    stats = p["stats_v2"]
    subset(stats, **paths, telemetry_level="audit", sample_seed=seed(ro), tile_samples_written=min(n, 512),
           sample_target_count=512, high_pressure_top_n=32, geo_i_tiles=1)
    subset(stats["component_census"], initialized=True, live_frontier_only=True, spanning_detected=not full)
    if not full:
        subset(p["spanning_trace"], detected=True)
        subset(p["spanning_trace"]["stitch_path"], reconstructed=True, final_bridge_present=True)


def histogram(dist, n, upper):
    subset(dist, total_count=n, sample_count=n)
    counts = {}
    for b in dist["buckets"]:
        v, k = b["value"], b["count"]
        require(type(v) is type(k) is int and 0 <= v <= upper and k > 0, "invalid histogram bucket")
        require(v not in counts, "duplicate histogram bucket")
        counts[v] = k
    require(sum(counts.values()) == n and list(counts) == sorted(counts), "histogram population / order")
    subset(dist, observed_max=max(counts), observed_min=min(counts))
    return Counter(counts)


def summarize(op):
    """Decode the 229 emitted bytes, including marked groups with no port."""
    faces = list(op[:4])
    total = sum(faces)
    groups = set(op[4:4+total])
    flags = op[196:228]
    for byte, marks in enumerate(flags):
        groups.update(1 + 8*(byte % 16) + k for k in range(8) if marks & (1 << k))
    require(total <= 192 and 0 not in groups and not any(op[4+total:196]), "face labels / padding")
    return dict(face_port_counts=faces, group_count=len(groups), max_face_port_count=max(faces),
                total_port_count=total, pressure_score=2*total + sum(bool(b) for b in flags),
                geo_i=any(flags[:16]), geo_o=any(flags[16:]))


def pressure_order(item):
    (i, j), t = item
    return (-t["pressure_score"], -t["total_port_count"], -t["group_count"],
            -t["max_face_port_count"], i, j)


def pressure_stats(stats, ro, seen, population):
    """Reconcile the three full histograms with all observed wires and the top 32."""
    offsets, cols, _ = grid(ro)
    hist = stats["distributions"]
    subset(hist, candidate_counts=None, gaussian_prime_counts=None)
    bins = {name: histogram(hist[name + "s"], offsets[-1], cap)
            for name, cap in (("group_count", 128), ("max_face_port_count", 192),
                              ("total_port_count", 192))}
    # Every positive group has a port or a mark, either of which gives nonzero pressure.
    positive = offsets[-1] - bins["group_count"][0]
    equal(population["high_pressure"], positive, "positive-pressure population")
    require(positive >= population["geo_I"] + population["geo_O"], "missing marked groups")
    require(bins["group_count"][0] <= bins["total_port_count"][0], "ports without groups")
    top = {}
    for t in stats["high_pressure"]:
        i, j = t["tile_i"], t["tile_j"]
        require(type(i) is type(j) is int and 0 <= i < len(cols) and cols[i][0] <= j <= cols[i][1],
                "inactive pressure tile")
        faces = t["face_port_counts"]
        require(len(faces) == 4 and all(type(x) is int and 0 <= x <= 192 for x in faces),
                "invalid pressure ports")
        subset(t, overflow=False, tile_index=offsets[i] + j - cols[i][0], score=t["pressure_score"],
               total_port_count=sum(faces), max_face_port_count=max(faces),
               geo_i=(i, j) == (0, 0), geo_o=(i, j) in outer_tiles(ro))
        groups, score = t["group_count"], t["pressure_score"]
        marks = t["geo_i"] + t["geo_o"]
        require(type(groups) is type(score) is int and 0 < groups <= 128 and score > 0, "invalid pressure")
        require(marks <= score - 2*sum(faces) <= marks * min(16, groups), "inconsistent mark pressure")
        classes = ["group"] + (["total_port", "max_face_port"] if sum(faces) else [])
        equal(t["classes"], classes + [k for k in ("geo_i", "geo_o") if t[k]], "pressure classes")
        require((i, j) not in top, "duplicate pressure tile")
        if (i, j) in seen:
            subset(t, **seen[i, j])
        top[i, j] = t
    equal(len(top), min(32, positive), "pressure list size")
    observed = {**top, **seen}
    leaders = sorted(((key, t) for key, t in observed.items() if t["pressure_score"]), key=pressure_order)
    equal(list(top), [key for key, _ in leaders[:32]], "highest observed pressures")
    remaining = {}
    for name, counts in bins.items():
        require(Counter(t[name] for t in observed.values()) <= counts, "sample outside " + name + " histogram")
        remaining[name] = (sum(k*v for k, v in counts.items()) -
                           sum(t[name] for t in observed.values()))
    # geo_I.port_population and geo_O.port_population count ports on faces
    # zero and one across the entire stream, including tiles without marks.
    peak, total = remaining["max_face_port_count"], remaining["total_port_count"]
    equal(bins["total_port_count"][0], bins["max_face_port_count"][0], "zero-port population")
    require(peak <= total <= 4*peak, "total ports outside histogram bounds")
    for side, face in (("I", 0), ("O", 1)):
        ports = stats["geo_"+side]["port_population"]
        inspected = sum(t["face_port_counts"][face] for t in observed.values())
        require(type(ports) is int and 0 <= ports-inspected <= peak, "face population")
        total -= ports - inspected
    require(0 <= total <= 2*peak, "remaining face population")
    return {key: t["pressure_score"] for key, t in leaders}


def check_samples(ro, p, manifest, raw):
    """Rebuild ranked selection over the available candidates and every manifest count."""
    offsets, cols, _ = grid(ro)
    n = min(512, offsets[-1])
    stats = p["stats_v2"]
    plan = manifest["sample_plan"]
    population = plan["population_counts"]
    equal(population["deterministic_random"], offsets[-1], "sampler population versus grid")
    outer = outer_tiles(ro)
    # The inner collar contains 103i and lies entirely below the next halo.
    axis = {(0, j) for j in range(cols[0][0], cols[0][1]+1)}
    diagonal = {(i, i) for i, (lo, hi) in enumerate(cols) if lo <= i <= hi}
    eligible = dict(geo_I={(0, 0)}, geo_O=outer, axis=axis, diagonal=diagonal)
    subset(population, **{kind: len(pool) for kind, pool in eligible.items()})
    subset(stats, geo_i_tiles=1, geo_o_tiles=len(outer))
    for side in ("I", "O"):
        subset(stats["geo_"+side], tile_population=population["geo_"+side])
    identity = dict(k_sq=34, r_inner=101, r_outer=ro, width=ro-101, claim_id=f"k34-r101-w{ro-101}",
                    region="full-octant", telemetry_level="audit", schema_version=2)
    basic = dict(seed=seed(ro), target_count=512, quotas=QUOTAS, rank_algorithm=VERSION)
    seen, selected = {}, []
    for line in raw.splitlines():
        sample = parse(line)
        equal(sorted(sample), sorted([*identity, "sample_plan", "sample_class", "tile", "tileop", "pressure"]),
              "sample fields")
        subset(sample, **identity, sample_plan=basic)
        i, j = sample["tile"]["i"], sample["tile"]["j"]
        require(type(i) is type(j) is int and 0 <= i < len(cols) and cols[i][0] <= j <= cols[i][1],
                "inactive tile")
        key = i, j
        require(key not in seen, "duplicate sample")
        equal(sample["tile"], dict(i=i, j=j, a_lo=256*i, b_lo=256*j), "tile coordinates")
        equal(sorted(sample["tileop"]), ["face_groups", "inner_flags", "n", "outer_flags", "tile_flags"],
              "wire fields")
        t = seen[key] = summarize(audit.packet(sample["tileop"]))
        subset(t, geo_i=key == (0, 0), geo_o=key in outer)
        equal(sample["pressure"], dict(score=t["pressure_score"]), "sample pressure")
        selected.append((sample["sample_class"], key))
    equal(len(seen), n, "sample count")
    scores = pressure_stats(stats, ro, seen, population)
    eligible["high_pressure"] = scores.keys()
    # The full random stream is checked separately by release/check_ranks.cpp.
    eligible["deterministic_random"] = (seen.keys() if ro == FULL else
                                       {(i, j) for i, (lo, hi) in enumerate(cols) for j in range(lo, hi+1)})
    expected, taken = [], set()
    counts, covered, exhausted, choices, quota_status = {}, {}, {}, [], {}
    for kind, quota in QUOTAS.items():
        pool = eligible[kind]
        target = n - len(expected) if kind == "deterministic_random" else quota

        def rank(key):
            return audit.sample_rank(VERSION, seed(ro), kind, *key, 101, ro, scores.get(key, 0))

        chosen = sorted(pool - taken, key=rank)[:target]
        expected.extend((kind, key) for key in chosen)
        taken.update(chosen)
        covered[kind] = len(seen.keys() & pool)
        counts[kind] = len(chosen)
        size = population[kind]
        done = size == covered[kind]
        require(counts[kind] <= covered[kind] <= size and (done or counts[kind] >= quota),
                "unmet sample quota for " + kind)
        exhausted[kind] = dict(population=size, population_exhausted=done)
        quota_status[kind] = dict(**exhausted[kind], emitted=counts[kind], quota=quota)
        choices.append({"class": kind, "description": f"deterministic stratified {kind} tile sample",
                        "target_count": quota, "population_exhausted": done})
    equal(selected, expected, "sample rank / eligibility")
    equal(sorted(population), sorted(QUOTAS), "population classes")
    plan = dict(**basic, classes=list(QUOTAS), emitted_count=n, population_counts=population,
                quota_status=quota_status, covered_counts=covered, sample_class_counts=counts)
    equal(manifest, dict(**identity, seed=seed(ro), sample_count=n, target_tile_samples=512,
                         class_counts=counts, population_exhaustion=exhausted, selection=choices,
                         sample_plan=plan, artifacts=dict(tile_sample_path=SAMPLES)), "sample manifest")
    return list(seen)


def census_report(ro, c):
    n = grid(ro)[0][-1]
    full = ro == FULL
    s = c["summary"]
    subset(c, k_sq=34, r_inner=101, r_outer=ro, schema="source34-v1", status=STATUS,
           prefix=dict(strict_inner=634, collar=60, reached=694))
    subset(s, tiles=n, inner_primes=60, source_components=1, meets_outer=not full)
    if full:
        subset(s, shell_primes=8_944_826_920_097)
    return dict(status=STATUS, reported_summary=s, checked_samples=min(512, n), r_outer=ro,
                direct_shell_check=not full, prefix_checked=True,
                scope="samples and consistency" if full else "direct control and samples")


def replay_cpu(ro, row, samples, census, cert, build, ranks):
    """Run only local checker binaries. No command supplied by the receipt is executed."""
    full = ro == FULL
    n = min(512, grid(ro)[0][-1])
    if full:
        audit.check_ranks(ranks, row, samples)
        audit.replay(row, samples, None, build)
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        wires, weights = t / SAMPLES, t / CENSUS
        wires.write_bytes(samples)
        weights.write_bytes(census)
        if not full:
            path, manifest = t / PATH, t / MANIFEST
            path.write_bytes(cert)
            points = parse(cert)
            subset(points, k_sq=34, r_inner=101, r_outer=ro, region="full-octant")
            expected = f"span certificate PASS: points={len(points['path'])}"
            equal(run([build / "span_cert_check", path]), expected, "control path")
            audit.pf.write_json(manifest, row["manifest"])
            output = run([build / "tile_sample_check", "--manifest", manifest, "--samples", wires])
            equal(output, f"tile sample check PASS: checked={n} manifest=checked", "control wires")
        output = run([build / "source32_check", "--k-sq", "34", "--outer", str(ro),
                      "--census", weights, "--samples", wires])
        equal(parse(output), census_report(ro, parse(census)), "weighted audit")
