# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check prime walks from their coordinates. Optionally compare K=40 to a full sweep."""

import argparse
from hashlib import sha256
import json
from math import isqrt
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent / "direct-annulus" / "evidence"
SUPPLEMENT = HERE.parents[1] / "paper/evidence/supplement/sweeps"
CASES = {"calibration": ("high", 80000000, 80015790), "lower": ("lower", 72739560, 72772328)}
K40 = ("k40", 855000001, 855262145)
ALL_CASES = {**CASES, "k40": K40, "far40": K40}
LAST_SLICE = 595312262
K40_START = (599521883, 609588812)
K40_TIP = (599595644, 609775515)
FAR_START = (98285235, 849332104)
J = (98423873, 849525442)
BASES = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def unique(pairs):
    obj = dict(pairs)
    require(len(obj) == len(pairs), "duplicate JSON key")
    return obj


def integer(x):
    require(type(x) is int and x >= 0, "expected a nonnegative integer")
    return x


def prime(n):
    """Strong tests to the first twelve prime bases using Python integer arithmetic."""
    require(0 <= n < 2**64, "outside the 64-bit primality range")
    if n < 2 or n % 2 == 0:
        return n == 2
    d, s = n - 1, 0
    while d % 2 == 0:
        d //= 2
        s += 1
    for base in BASES:
        if base >= n:
            continue
        x = pow(base, d, n)
        if x == 1 or x == n - 1:
            continue
        for _ in range(s - 1):
            x = x * x % n
            if x == n - 1:
                break
        else:
            return False
    return True


def point(row):
    require(type(row) is dict and set(row) == {"a", "b"}, "expected a coordinate pair")
    return integer(row["a"]), integer(row["b"])


def norm(p):
    return p[0] ** 2 + p[1] ** 2


def cutoff(n, k):
    """Largest integer T with T ≤ √n + √k. Keep the cross term inside the root."""
    return isqrt(n + k + isqrt(4*n*k))


def outer_threshold(R, k):
    """Least squared norm in the closed outer collar."""
    return 0 if R*R <= k else R*R + k - isqrt(4*k*R*R)


def check_path(doc):
    """Establish a crossing from the coordinates before reading any sweep."""
    require(type(doc) is dict and set(doc) == {
        "schema_version", "k_sq", "r_inner", "r_outer", "region", "source", "path"
    }, "unexpected path fields")
    require(integer(doc["schema_version"]) == 1 and doc["region"] == "full-octant",
            "expected a version 1 full-octant path")
    require(type(doc["source"]) is str and 1 <= len(doc["source"]) <= 256, "invalid source")
    k = integer(doc["k_sq"])
    require(k in (36, 40), "unsupported squared jump")
    r, R = integer(doc["r_inner"]), integer(doc["r_outer"])
    require(2 <= r < R <= 10**9, "unsupported radii")
    path = doc["path"]
    require(type(path) is list and len(path) >= 2, "need at least two points")
    require(norm(point(path[0])) <= r*r + k + isqrt(4*k*r*r), "missed inner collar")
    require(norm(point(path[-1])) >= outer_threshold(R, k), "missed outer collar")

    seen = set()
    peak, inward, previous = 0, 0, None
    for i, row in enumerate(path):
        p = a, b = point(row)
        n = norm(p)
        require(a <= b and r*r <= n <= R*R, f"outside annulus at {i}")
        require(p not in seen, f"repeated vertex at {i}")
        seen.add(p)
        if previous is not None:
            jump = (a-previous[0])**2 + (b-previous[1])**2
            require(0 < jump <= k, f"illegal jump at {i}")
            inward += n < norm(previous)
        valid = prime(n) if a else b % 4 == 3 and prime(b)
        require(valid, f"nonprime vertex at {i}")
        peak = max(peak, n)
        previous = p
    return peak, inward


def match_tip(name, doc, peak, tip):
    """The search stays at or below the tip norm and uses the last possible collar."""
    _, r, R = ALL_CASES[name]
    k = 36 if name in CASES else 40
    require((doc["k_sq"], doc["r_inner"]) == (k, r), "incompatible jump or inner radius")
    require(point(doc["path"][-1]) == tip, "wrong tip")
    require(norm(tip) == peak, "the tip must attain the walk's peak")
    require(doc["r_outer"] == min(R, cutoff(peak, k)), "inconsistent integer cutoff")


def match_k40(doc, peak, inward):
    """Identify the published positive example without assuming any sweep result."""
    match_tip("k40", doc, peak, K40_TIP)
    require(point(doc["path"][0]) == K40_START, "wrong K=40 start")
    require(peak == 731341114997289961 and doc["r_outer"] == 855184848,
            "wrong K=40 endpoint norm or collar")
    require(len(doc["path"]) == 162856 and inward == 58061, "wrong K=40 walk counts")
    require(search_options(40, doc["source"]) == ["--corridor", "8192"], "wrong K=40 search")
    require(all(row["a"] >= LAST_SLICE for row in doc["path"]), "leaves the last slice")


def match_far40(doc, peak, inward):
    """Bind the second, longer crossing separately from the last piece."""
    match_tip("far40", doc, peak, J)
    require(point(doc["path"][0]) == FAR_START, "wrong start for the walk to J")
    require(peak == 731380735381615493 and doc["r_outer"] == 855208013,
            "wrong endpoint norm or collar at J")
    require(len(doc["path"]) == 184313 and inward == 67136, "wrong counts for the walk to J")
    require(search_options(40, doc["source"]) == ["--corridor", "8192"], "wrong search for J")
    require(all(94494009 <= row["a"] < 103943410 for row in doc["path"]),
            "walk to J leaves piece 10")


def record_interval(name, record, full):
    _, r, R = ALL_CASES[name]
    k = 36 if name in CASES else 40
    require(record["schema"] == f"direct{k}-superset-v1" and integer(record["k_sq"]) == k,
            "wrong sweep schema or squared jump")
    require(integer(record["inner"]) == r and integer(record["outer"]) == R,
            "incompatible annuli")
    end = isqrt(R*R//2)+1
    a, b = integer(record["x_begin"]), integer(record["x_end"])
    require(integer(record["full_x_end"]) == end and 0 <= a < b <= end, "bad sweep extent")
    if full:
        require(record["scope"] == "FULL" and record["result"] == "NO_CROSSING_IN_SUPERGRAPH"
                and (a, b) == (0, end), "expected complete full-octant exclusion")
    else:
        require(record["scope"] == "SLICE" and record["result"] == "SLICE_ONLY"
                and record["first_outer_without_candidate_crossing"] is None
                and record["nested"] == [] and (a, b) != (0, end),
                "expected a partial candidate record")
    return a, b


def record_tip(record):
    row = record["farthest"]
    require(type(row) is list and len(row) == 2, "missing endpoint coordinates")
    tip = x, y = integer(row[0]), integer(row[1])
    require(record["x_begin"] <= x < record["x_end"] and x <= y, "tip outside sweep")
    require(norm(tip) == integer(record["max_inner_connected_norm_sq"]), "record norm mismatch")
    return tip


def match_sweep(name, doc, peak, record):
    """Bind a checked walk to a reported upper bound for this annulus."""
    record_interval(name, record, full=True)
    match_tip(name, doc, peak, record_tip(record))
    first = integer(record["first_outer_without_candidate_crossing"])
    require(first == doc["r_outer"]+1 <= record["outer"], "wrong first clear radius")
    rows = record["nested"]
    require(type(rows) is list and rows and rows[-1]["outer"] == record["outer"],
            "missing full outer radius")
    for row in rows:
        R = integer(row["outer"])
        threshold = outer_threshold(R, doc["k_sq"])
        require(record["inner"] < R <= record["outer"] and
                integer(row["threshold_sq"]) == threshold and
                row["candidate_crossing"] is (peak >= threshold), "wrong nested collar")


def checksums(path):
    entries = {}
    for line in path.read_text(encoding="ascii").splitlines():
        item = re.fullmatch(r"([0-9a-f]{64})  ([A-Za-z0-9._-]+)", line)
        require(item is not None and item[2] not in entries, f"bad checksum in {path}")
        entries[item[2]] = item[1]
    return entries


def bound_bytes(path, digest):
    raw = path.read_bytes()
    require(sha256(raw).hexdigest() == digest, f"{path.name} hash mismatch")
    return raw


def load_sweep(name, folder=EVIDENCE, *, last=False):
    """Bind canonical files. The separate direct-annulus checker audits the full execution."""
    case, _, R = ALL_CASES[name]
    digests = checksums(folder/"SHA256SUMS")
    record, manifest = f"{case}.json", f"{case}.manifest.json"
    require(record in digests and manifest in digests, f"missing full {case} sweep or manifest")
    raw = bound_bytes(folder/record, digests[record])
    merged = json.loads(raw, object_pairs_hook=unique)
    info = json.loads(bound_bytes(folder/manifest, digests[manifest]), object_pairs_hook=unique)
    require(info["schema"] == "direct-annulus-execution-v1" and info["case"] == case and
            info["record_sha256"] == digests[record], "record and manifest disagree")
    require(not last or name == "k40", "last piece is only for the walk to T")
    if case == "k40":
        require(info["mode"] == "chunks", "expected a merged K=40 run")
        pieces = info["pieces"]
        require(type(pieces) is list and 2 <= len(pieces) <= 4096, "bad partition count")
        end = isqrt(R*R//2)+1
        for i, part in enumerate(pieces):
            local = part["record"]
            expected = end*i//len(pieces), end*(i+1)//len(pieces)
            require(integer(part["index"]) == i and
                    record_interval(name, local, full=False) == expected,
                    "missing or reordered slice")
            if integer(local["max_inner_connected_norm_sq"]):
                require(norm(record_tip(local)) <= integer(merged["max_inner_connected_norm_sq"]),
                        "merged upper bound lost a slice maximum")
            else:
                require(local["farthest"] is None, "zero slice maximum with a tip")
        if last:
            require(len(pieces) == 64 and pieces[-1]["record"]["x_begin"] == LAST_SLICE,
                    "wrong partition for the last piece")
            return pieces[-1]["record"]
    else:
        require(info["mode"] == "single", "expected a single full K=36 run")
    return merged


def check_one_more(doc):
    try:
        check_path(dict(doc, r_outer=doc["r_outer"]+1))
    except ValueError as exc:
        if str(exc) == "missed outer collar":
            return
        raise
    raise ValueError("the walk still reaches the collar one unit farther out")


def check_external(binary, path, doc, temp, reject):
    subprocess.run([binary, path], check=True)
    if reject:
        wider = temp/"wider.json"
        with wider.open("w", encoding="utf-8") as stream:
            json.dump(dict(doc, r_outer=doc["r_outer"]+1), stream)
        test = subprocess.run([binary, wider], capture_output=True, text=True)
        require(test.returncode == 1 and "last point is not in geo_O" in test.stderr,
                "span_cert_check did not reject the wider shell for the expected reason")


def search_options(k, source):
    modes = {f"reverse{k} independent prime BFS": [],
             f"reverse{k} independent prime best-first": ["--greedy"]}
    if source in modes:
        return modes[source]
    match = re.fullmatch(rf"reverse{k} independent prime corridor ([1-9][0-9]{{0,3}})", source)
    require(match and int(match[1]) <= 8192 and int(match[1]) % 128 == 0, "unknown search order")
    return ["--corridor", match[1]]


def replay(binary, name, doc, raw, opt):
    _, r, R = ALL_CASES[name]
    k = doc["k_sq"]
    a, b = point(doc["path"][-1])
    args = [binary, "--k-sq", str(k), *search_options(k, doc["source"]),
            "--max-expanded", str(opt.max_expanded), "--max-points", str(len(doc["path"])),
            *map(str, (r, R, a, b, opt.memory_mib))]
    result = subprocess.check_output(args)
    require(result == raw, "replay differs from the checked walk")
    print(f"PASS replay   SHA-256 {sha256(raw).hexdigest()}", flush=True)


def verify(name, opt, temp, digests):
    path = opt.candidate or HERE/f"{name}.json"
    if opt.candidate:
        raw = bound_bytes(path, opt.sha256) if opt.sha256 else path.read_bytes()
    else:
        require(path.name in digests, f"{name} has no published walk hash")
        raw = bound_bytes(path, digests[path.name])
    doc = json.loads(raw, object_pairs_hook=unique)
    peak, inward = check_path(doc)
    if opt.candidate:
        if opt.slice:
            record = json.loads(opt.slice.read_bytes(), object_pairs_hook=unique)
            record_interval(name, record, full=False)
            tip = record_tip(record)
        else:
            tip = tuple(opt.tip)
        match_tip(name, doc, peak, tip)
    elif name == "k40":
        match_k40(doc, peak, inward)
        if opt.match_k40_sweep:
            match_tip(name, doc, peak, record_tip(load_sweep(name, last=True)))
            print("Matched the maximum in the last piece only (columns 595312262 and up).")
    elif name == "far40":
        match_far40(doc, peak, inward)
        if opt.match_k40_sweep:
            match_sweep(name, doc, peak, load_sweep(name))
            print("Matched the maximum in the whole octant.")
    else:
        match_sweep(name, doc, peak, load_sweep(name))
    reject = doc["r_outer"] == cutoff(peak, doc["k_sq"])
    if reject:
        check_one_more(doc)
    result = f"same path fails at {doc['r_outer']+1:,}" if reject else "clipped at full radius"
    label = "K=40 candidate" if opt.candidate else name
    print(f"PASS {label}   points {len(doc['path']):,}   inward {inward:,}   norm {peak:,}"
          f"   outer {doc['r_outer']:,}   {result}", flush=True)
    if opt.span_checker:
        check_external(opt.span_checker.resolve(), path, doc, temp, reject)
    if opt.replay:
        replay(temp/"reverse36", name, doc, raw, opt)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--case", choices=ALL_CASES, help="default is all published walks")
    mode.add_argument("--candidate", type=Path, help="check one K=40 walk without a full sweep")
    binding = parser.add_mutually_exclusive_group()
    binding.add_argument("--tip", type=int, nargs=2, metavar=("X", "Y"), help="expected candidate tip")
    binding.add_argument("--slice", type=Path, help="partial K=40 record giving the tip")
    parser.add_argument("--sha256", help="expected SHA-256 of a candidate walk")
    parser.add_argument("--match-k40-sweep", action="store_true",
                        help="match T to the last piece and the longer crossing to the full octant")
    parser.add_argument("--replay", action="store_true", help="build and rerun the C++ search")
    parser.add_argument("--span-checker", type=Path, help="path to span_cert_check")
    parser.add_argument("--memory-mib", type=int, default=768, help="search memory budget")
    parser.add_argument("--max-expanded", type=int, default=0, help="optional replay expansion limit")
    opt = parser.parse_args()
    if opt.candidate and not (opt.tip or opt.slice):
        parser.error("--candidate requires --tip X Y or --slice FILE")
    if not opt.candidate and (opt.tip or opt.slice or opt.sha256 is not None):
        parser.error("--tip, --slice and --sha256 belong to --candidate")
    if opt.sha256 is not None and not re.fullmatch("[0-9a-f]{64}", opt.sha256):
        parser.error("invalid SHA-256")
    if opt.match_k40_sweep and (opt.candidate or opt.case not in (None, "k40", "far40")):
        parser.error("--match-k40-sweep requires the published K=40 walk")
    digests = checksums(HERE/"SHA256SUMS")
    source = HERE/"reverse36.cpp"
    bound_bytes(source, digests[source.name])
    names = list(ALL_CASES)
    if opt.candidate or opt.case:
        names = ["k40" if opt.candidate else opt.case]
    with tempfile.TemporaryDirectory() as tmp:
        temp = Path(tmp)
        if opt.replay:
            subprocess.run([os.environ.get("CXX", "c++"), "-O3", "-std=c++17", "-Wall", "-Wextra",
                            "-Werror", source, "-o", temp/"reverse36"], check=True)
        for name in names:
            verify(name, opt, temp, digests)
    if any(name not in CASES for name in names) and not opt.match_k40_sweep:
        print("K=40 positive crossing only. No K=40 upper bound was checked.")
    if any(name in CASES for name in names) or opt.match_k40_sweep:
        print("Matched the requested sweep records. Upper bounds depend on the sweep computations.")
    print("Reachability from zero is a separate question.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, TypeError, KeyError, ValueError, subprocess.CalledProcessError) as exc:
        sys.exit(f"verification failed: {exc}")
