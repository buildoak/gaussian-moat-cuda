"""A six-unit crossing read from the nearest known approach to a fixed rim."""

from __future__ import annotations

import argparse
import gzip
from hashlib import sha256
import json
from math import isqrt
import os
from pathlib import Path
import subprocess
import tempfile

from verify import (SUPPLEMENT, HERE, bound_bytes, check_external, check_path, checksums,
                    integer, norm, point, require, unique)

BASE = 66269534
RIM = 66869534


def start_radius(n):
    """Least integer t for which a point of squared norm n is at radius ≤ t + 6."""
    require(integer(n) > 36, "need a point farther than one jump from zero")
    t = isqrt(n - 1) - 5
    require((t + 5)**2 < n <= (t + 6)**2, "check the rounding")
    return t


def inspect(doc):
    peak, inward = check_path(doc)
    require((doc["r_outer"], doc["k_sq"]) == (RIM, 36), "wrong outer radius or jump limit")
    walk = list(map(point, doc["path"]))
    a, b = walk[0], walk[-1]
    n = norm(a)
    t = start_radius(n)
    require(doc["r_inner"] == t and BASE < t < RIM - 12, "wrong inner radius")
    require(n == min(map(norm, walk)), "walk goes below the starting norm")
    require(peak == norm(b) and max(map(norm, walk[:-1])) < (RIM - 6)**2,
            "walk must stop at the first outer mark")
    full = sum((x-u)**2+(y-v)**2 == 36 for (x, y), (u, v) in zip(walk, walk[1:]))
    return {"first": a, "second": walk[1], "last": b, "squared": n, "final_squared": peak,
            "inner": t, "width": RIM-t, "jumps": len(walk)-1, "inward": inward,
            "six": full, "short_by": n-(t+5)**2, "room": (t+6)**2-n}


def positions(walk, report):
    """Match the two starting points set aside by the separate exclusion test."""
    for name in ("first", "second"):
        point_ = walk[name]
        require(list(map(integer, report[name])) == [*point_, norm(point_)],
                "different " + name + " prime in the check of the outside")
    r = walk["inner"]
    require((r+1)**2 <= walk["squared"] <= (r+6)**2 < norm(walk["second"]) <= (r+7)**2,
            "the second prime should become available one unit later")
    # The minimum check in inspect() also keeps every subsequent landing in the new ring.
    require(walk["squared"] >= (r+5)**2, "stronger bound for the proof in Below.lean")


def compare(record, walk):
    require(record["schema"] == "direct36-two-directions-v1", "reverse join required")
    require(tuple(integer(record[k]) for k in ("k_sq", "inner", "outer")) ==
            (36, BASE, RIM), "wrong geometry for the upper and lower bounds")
    first = tuple(map(integer, record["nearest"]))
    n = integer(record["min_outer_connected_norm_sq"])
    require(first == walk["first"] and n == norm(first) == walk["squared"], "gap at the start")
    require((BASE + 6)**2 < n <= (RIM - 6)**2, "need room for the argument from outside")
    return start_radius(n)


def native(binary, path, doc, folder):
    check_external(binary, path, doc, folder, False)
    shorter = folder / "start-one-earlier.json"
    shorter.write_text(json.dumps(dict(doc, r_inner=doc["r_inner"] - 1)))
    result = subprocess.run([binary, shorter], capture_output=True)
    require(result.returncode == 1 and b"first point is not in geo_I" in result.stderr,
            "C++ should reject this start at the preceding radius")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--span-checker", type=Path, help="also run both C++ collar checks")
    parser.add_argument("--replay", action="store_true", help="repeat the search for this walk")
    parser.add_argument("--match", action="store_true", help="compare with the saved join")
    args = parser.parse_args()
    sums = checksums(HERE / "SHA256SUMS")
    name = "inlet36.json.gz"
    raw = gzip.decompress(bound_bytes(HERE/name, sums[name]))
    doc = json.loads(raw, object_pairs_hook=unique)
    walk = inspect(doc)
    print("SHA-256 of the uncompressed coordinate file", sha256(raw).hexdigest())
    print("Walk on primes", walk, flush=True)
    report = SUPPLEMENT / "below.json"
    hashes = checksums(SUPPLEMENT / "SHA256SUMS")
    positions(walk, json.loads(bound_bytes(report, hashes[report.name]), object_pairs_hook=unique))
    print("The two positions agree with below.json. See the supplement for the historical outside check.")
    try:
        check_path(dict(doc, r_inner=walk["inner"] - 1))
    except ValueError as err:
        require(str(err) == "missed inner collar", "unexpected reason for rejection")
    else:
        raise ValueError("the same walk starts one unit earlier")
    if args.match:
        name = "wide36.ends.json"
        record = json.loads(bound_bytes(SUPPLEMENT/name, hashes[name]), object_pairs_hook=unique)
        for key, name in (("record_sha256", "wide36.json"),
                          ("archive_sha256", "wide36-cuts.tar.xz")):
            bound_bytes(SUPPLEMENT/name, hashes[name])
            require(record[key] == hashes[name], "the join concerns different data")
        t = compare(record, walk)
        print(f"First inner radius {t:,}, subject to the wide sweep.")
        print("For the independent join, see paper/evidence/supplement/README.md.")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        if args.span_checker:
            path = folder / "crossing.json"
            path.write_bytes(raw)
            native(args.span_checker.resolve(), path, doc, folder)
        if args.replay:
            bound_bytes(HERE/"reverse36.cpp", sums["reverse36.cpp"])
            exe = folder/"walk"
            subprocess.run([os.environ.get("CXX", "c++"), "-std=c++17", "-O3",
                            HERE/"reverse36.cpp", "-o", exe], check=True)
            command = [exe, "--outward", "--corridor", "128", "--max-points",
                       str(len(doc["path"])), *map(str, (walk["inner"], RIM, *walk["first"], 3200))]
            require(subprocess.check_output(command) == raw, "search returned a different walk")
            print("Search reproduced all the coordinates byte for byte.")


if __name__ == "__main__":
    main()
