"""Which two primes gave the extra start away? Check the short K=36 annulus."""
from __future__ import annotations

import argparse
import gzip
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
import tempfile

from verify import (HERE, SUPPLEMENT, bound_bytes, check_external, check_one_more, check_path,
                    checksums, cutoff, norm, outer_threshold, point, require, unique)


INNER, OUTER = 66607390, 66869534
TIP = (33129139, 58086090)
SEED = (12421548, 65438905)
FINAL = ((12460244, 65698371), (12460249, 65698374), (12460245, 65698378))
WALK_SHA = "49095501626ccd60b4ed44433acffc2725bd0beb94e2ffa8067e0f242f72d6a0"


def details(doc, peak, inward):
    require((doc["k_sq"], doc["r_inner"], doc["r_outer"], doc["source"]) ==
            (36, INNER, OUTER, "reverse36 independent prime corridor 128"), "wrong walk")
    points = tuple(map(point, doc["path"]))
    require(len(points) == 280810 and points[0] == SEED and points[-3:] == FINAL, "bookends")
    require(inward == 106584, "inward count")
    six = sum(norm((x-u, y-v)) == 36 for (u, v), (x, y) in zip(points, points[1:]))
    require(six == 32603, "full jumps")
    require(min(map(norm, points)) == norm(SEED), "the start should be the nearest")
    require(norm(FINAL[-1]) == peak == 4471534577290909, "the last prime should be the farthest")
    require(outer_threshold(OUTER, 36)-norm(TIP) == 72573363, "collar clearance")
    require(OUTER**2-peak == 86247, "last landing clearance")
    require(peak-norm(TIP) == 874921488, "difference of squared norms")
    require([i for i, p in enumerate(points) if norm(p) > norm(TIP)] == [280808, 280809],
            "only the last two landings can be past the reported tip")
    last = cutoff(peak, 36)
    require(last-INNER == 262149 and peak >= outer_threshold(last, 36), "last valid collar")
    # Making the disk larger preserves membership of every earlier point.
    widened = dict(doc, r_outer=last)
    check_one_more(widened)
    return widened


def match(record, peak):
    require((record["k_sq"], record["inner"], record["outer"]) == (36, INNER, OUTER),
            "wrong search geometry")
    require(record["result"] == "INCONCLUSIVE_SUPERGRAPH_CROSSING" and
            record["first_outer_without_candidate_crossing"] is None,
            "the walk contradicts a negative verdict")
    require(record["max_inner_connected_norm_sq"] >= peak, "search missed the end of this walk")
    return record["max_inner_connected_norm_sq"] - peak


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--span-checker", type=Path, help="also use the C++ verifier")
    parser.add_argument("--match", action="store_true", help="compare with the completed short sweep")
    parser.add_argument("--replay", action="store_true", help="repeat the search from the last point")
    opt = parser.parse_args()
    sums = checksums(HERE / "SHA256SUMS")
    name = "guest36.json.gz"
    raw = gzip.decompress(bound_bytes(HERE/name, sums[name]))
    require(sha256(raw).hexdigest() == WALK_SHA, "unpacked SHA-256")
    doc = json.loads(raw, object_pairs_hook=unique)
    peak, inward = check_path(doc)
    wide = details(doc, peak, inward)
    print(f"PASS 280,809 jumps, {inward:,} inward, 32,603 of length six. Only the last two "
          f"landings exceed {norm(TIP):,}.")
    print(f"This walk reaches width {wide['r_outer']-INNER:,}, then misses by 86,247 "
          "in squared norm. Other walks remain possible.")
    if opt.match:
        name = "tip36.json"
        value = checksums(SUPPLEMENT/"SHA256SUMS")[name]
        job = json.loads(bound_bytes(SUPPLEMENT/name, value), object_pairs_hook=unique)
        require(tuple(job["proposal"]) == TIP, "wrong proposal")
        print("Additional squared distance in the enlarged graph", match(job["record"], peak))

    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        if opt.span_checker:
            for item in (doc, wide):
                place = folder / "guest.json"
                place.write_text(json.dumps(item))
                check_external(opt.span_checker.resolve(), place, item, folder, item is wide)
        if opt.replay:
            bound_bytes(HERE/"reverse36.cpp", sums["reverse36.cpp"])
            exe = folder/"walk"
            subprocess.run([os.environ.get("CXX", "c++"), "-O3", "-std=c++17",
                            HERE/"reverse36.cpp", "-o", exe], check=True)
            args = [exe, "--k-sq", "36", "--corridor", "128", "--max-points", "280810",
                    *map(str, (INNER, OUTER, *FINAL[-1], 2050))]
            require(subprocess.check_output(args) == raw, "search returned a different walk")
            print("Search agrees with the uncompressed file byte for byte.")


if __name__ == "__main__":
    main()
