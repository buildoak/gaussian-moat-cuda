# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Keep both circles still. Change the permitted jump length without changing the edges."""

import argparse
import json
from math import isqrt

from last_metre import absolute, branches, ENDS, load, splice
from verify import (EVIDENCE, K40_START, bound_bytes, checksums, check_path, cutoff,
                    load_sweep, match_k40, match_sweep, match_tip, norm, outer_threshold,
                    point, require, unique)

OLD = 855000001
INNER = (OLD-1, OLD-2)
OUTER = 855184849
SHOWN = range(40, 50)
SITES = {key: absolute(p) for key, (p, _, _) in ENDS.items()}


def jumps(k):
    """Even coordinate sum. The only prime of even norm is below all our rings."""
    d = isqrt(k)
    return {(x, y) for x in range(-d, d+1) for y in range(-d, d+1)
            if 0 < x*x + y*y <= k and (x+y) % 2 == 0}


def meets(n, radius, k):
    """For either circle, |√n − radius| ≤ √k. No subtraction of nearby floats."""
    return (n-radius**2-k)**2 <= 4*radius**2*k


def first_k(n, radius):
    # ceil((√n − radius)²)
    k = n+radius**2-isqrt(4*radius**2*n)
    require(meets(n, radius, k) and (k == 0 or not meets(n, radius, k-1)),
            "failed to bracket the collar")
    return k


def compute():
    require(len(jumps(40)) == 68 and all(jumps(k) == jumps(40) for k in SHOWN),
            "edge set varies in the stated range")
    require(jumps(39) < jumps(40) < jumps(50), "range can be prolonged")
    start = norm(K40_START)
    for r in INNER:
        require(r < OLD and OLD**2 <= start and meets(start, r, min(SHOWN)),
                "the common start fails the moved inner collar")
        # Any start already above the old radius is in the old inner collar.
        # Otherwise use the first step out of the old inner disk. All such
        # steps still have length at most √40.
        require(r+isqrt(max(SHOWN)) <= OLD+isqrt(min(SHOWN)),
                "the new collar may extend too far")
    # Either move alone keeps the original walk admissible. Moving one more
    # unit would lose that witness at K=40.
    require(not meets(start, INNER[-1]-1, 40), "the common start goes farther back")
    thresholds = {name: first_k(norm(p), OUTER) for name, p in SITES.items()}
    require(thresholds == {"T": 42, "U": 48, "V": 51, "D": 71},
            "check the four squared gaps")
    print("First integer K covering the final radial gap at each point", thresholds)
    print("These are collar tests only. New edges first appear at K = 50.")
    for k in SHOWN:
        good = ""
        for name, p in SITES.items():
            n = norm(p)
            require(n < OUTER**2, "point is outside the new ring")
            include = k >= thresholds[name]
            require((n >= outer_threshold(OUTER, k)) == include == meets(n, OUTER, k),
                    "two tests for the collar disagree")
            if include:
                good += name
        require(good == ("" if k < 42 else "T" if k < 48 else "TU"), "changed table")
        limit = cutoff(norm(SITES["T"]), k)
        require(limit == OUTER - (k < 42), "wrong outer limit at T")
        require(outer_threshold(limit+1, k) > norm(SITES["T"]) >= outer_threshold(limit, k),
                "limit is not sharp")
        print(f"K = {k}   finishes at {OUTER} among the four: {good or 'none':4}   "
              f"last width via T: {limit-INNER[0]} or {limit-INNER[1]}")


def check_records(doc, n):
    """Compare upper bounds only. Use edge_replay.py to check the merges themselves."""
    base = load_sweep("k40")
    match_sweep("k40", doc, n, base)
    digests = checksums(EVIDENCE/"SHA256SUMS")
    raw = bound_bytes(EVIDENCE/"one-jump.json", digests["one-jump.json"])
    report = json.loads(raw, object_pairs_hook=unique)
    require(report["schema"] == "last-join-v1" and report["base_sha256"] == digests["k40.json"],
            "wrong last join")
    for key, name in (("original_join", "T"), ("altered_join", "U"), ("other_join", "D")):
        totals = report[key]["totals"]
        require(tuple(totals["farthest"]) == SITES[name] and
                totals["max_inner_connected_norm_sq"] == norm(SITES[name]),
                f"unexpected {key} maximum")
    # A first step past the old bound could not skip the old outer circle.
    require(cutoff(n, 40) < base["outer"], "no spare room for a step beyond T")
    require(norm(SITES["D"]) < outer_threshold(OUTER, max(SHOWN)),
            "another destination may have entered the collar")
    print("PASS matching sweep maxima. Upper bounds depend on the recorded computation.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--match-sweep", action="store_true",
                        help="require the matching K=40 full and modified records")
    opt = parser.parse_args()
    compute()
    walk, side = load()
    for name, doc in splice(walk, branches(side)).items():
        peak, inward = check_path(doc)
        match_tip("k40", doc, peak, SITES[name])
        require(point(doc["path"][0]) == K40_START and peak < (OUTER-1)**2,
                "route leaves the smaller of the two outer circles")
        if name == "T":
            match_k40(doc, peak, inward)
            if opt.match_sweep:
                check_records(doc, peak)
    print("PASS four walks inside both circles for all twenty settings.")


if __name__ == "__main__":
    main()
