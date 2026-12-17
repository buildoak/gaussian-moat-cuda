# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Three finishes at width 184847, and a fourth at 184845. No sweep is assumed."""

import argparse
from collections import deque
from functools import cache
import json
from math import isqrt
from pathlib import Path
import tempfile

from verify import (HERE, K40_TIP, bound_bytes, check_external, check_one_more, check_path,
                    match_k40, match_tip, norm, point, prime, require, unique)

T, U, V, D = (0, 0), (41, -41), (56, -56), (48, -50)
F, G = (-18, -70), (51, -83)
SKIP = {(-13, -9), (-7, -7), (-4, -4), (-1, -5), T}
ORIGINAL = "f2df7b2f58088584ad39a6a0cda95a96715081ebd4cf5a31665e2455e0576a92"
BRANCHES = "454985ce031e34fe230c3a9fc050a434379595e790a16dde157388e9a941c861"
ENDS = {"T": (T, 20, 184847915494814941), "U": (U, 35, 184847427444735786),
        "V": (V, 29, 184847248890810952), "D": (D, 31, 184845918052445851)}
SCALE = 10**12


def absolute(p):
    return K40_TIP[0]+p[0], K40_TIP[1]+p[1]


def floor_width(n, scale):
    """Floor of scale × (√n + √40 − 855000001), entirely in integers."""
    return isqrt(scale**2 * (n+40) + isqrt(160*n*scale**4)) - 855000001*scale


def strict_interval(n, scale, tick):
    """No rounding at a tie. Check both strict signs after squaring."""
    a = 855000001*scale + tick
    b = (n+40)*scale**2
    return 0 < a*a-b and (a*a-b)**2 < 160*n*scale**4 < ((a+1)**2-b)**2


def load():
    walk = json.loads(bound_bytes(HERE/"k40.json", ORIGINAL), object_pairs_hook=unique)
    side = json.loads(bound_bytes(HERE/"last-metre.json", BRANCHES), object_pairs_hook=unique)
    return walk, side


def branches(side):
    require(set(side) == {"offsets_from", "F_to_G", "G_to_U", "G_to_V"},
            "unknown branches")
    require(tuple(side["offsets_from"]) == K40_TIP, "wrong origin for offsets")

    def section(key, x, y, length):
        route = side[key]
        require(len(route) == length+1 and all(
            type(pair) is list and len(pair) == 2 and
            all(type(v) is int and abs(v) <= 128 for v in pair) for pair in route),
            f"{key} must contain {length+1} local points")
        path = list(map(tuple, route))
        require(path[0] == x and path[-1] == y, f"wrong ends of {key}")
        return path

    stem = section("F_to_G", F, G, 23)
    routes = {name: stem + section("G_to_"+name, G, tip, jumps)[1:]
              for name, tip, jumps in (("U", U, 12), ("V", V, 6))}
    # At the last point before V we can turn towards D instead.
    routes["D"] = routes["V"][:-1] + [(46, -58), (48, -52), D]
    return routes


def find():
    """Find the tails without using their shared fork G or any saved interior sites."""
    offsets = [(x, y) for x in range(-6, 7) for y in range(-6, 7)
               if 0 < x*x+y*y <= 40 and (x+y) % 2 == 0]

    @cache
    def allowed(p):
        # This entire square is off-axis, in the octant, inside the original
        # wide scan. Check the narrower annulus as well.
        q = absolute(p)
        n = norm(q)
        return (p not in SKIP and max(map(abs, p)) <= 128 and
                855000001**2 <= n <= 855184848**2 and prime(n))

    queue = deque([F])
    previous = {F: None}
    while queue and (U not in previous or V not in previous or D not in previous):
        p = queue.popleft()
        for i, j in offsets:
            q = p[0]+i, p[1]+j
            if q not in previous and allowed(q):
                previous[q] = p
                queue.append(q)

    def path(q):
        seq = []
        while q is not None:
            seq.append(q)
            q = previous[q]
        return seq[::-1]

    require({U, V, D}.issubset(previous), "failed to recover all the tails")
    return {"U": path(U), "V": path(V), "D": path(D)}


def splice(walk, routes):
    path = walk["path"]
    prefix = path[:-20]
    require(len(prefix) == 162836 and point(prefix[-1]) == absolute(F), "wrong fork")
    require([point(row) for row in path[-4:]] == [
        absolute(p) for p in [(-13, -9), (-7, -7), (-4, -4), T]], "wrong T suffix")
    other = {absolute(p) for p in SKIP}
    require(all(point(row) not in other for row in prefix), "prefix enters the last four or P")
    result = {"T": walk}
    for name, route in routes.items():
        require(route[0] == F and SKIP.isdisjoint(route), f"{name} uses a forbidden point")
        tail = [dict(zip(("a", "b"), absolute(p))) for p in route[1:]]
        result[name] = dict(walk, path=prefix+tail, source="K40 branch from F to "+name,
                            r_outer=855000001+ENDS[name][2]//SCALE)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--search", action="store_true", help="find the three detours again")
    parser.add_argument("--span-checker", type=Path, help="also run span_cert_check on all routes")
    parser.add_argument("--out", type=Path, help="new directory for full coordinate files")
    opt = parser.parse_args()
    walk, side = load()
    routes = branches(side)
    if opt.search:
        require(find() == routes, "local breadth-first search did not reproduce all paths")
        print("PASS recovered all three detours from F")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        if opt.out:
            opt.out.mkdir(parents=True, exist_ok=False)
        for name, doc in splice(walk, routes).items():
            tip, jumps, tick = ENDS[name]
            n, inward = check_path(doc)
            if name == "T":
                match_k40(doc, n, inward)
            match_tip("k40", doc, n, absolute(tip))
            check_one_more(doc)
            require(len(doc["path"]) == 162836+jumps, "incorrect count")
            if name != "D":
                require(sum(absolute(tip)) == sum(K40_TIP), "the three ends should be collinear")
            require(floor_width(n, SCALE) == tick and strict_interval(n, SCALE, tick),
                    f"{name} has the wrong threshold")
            print(f"PASS {name}   {len(doc['path'])-1:,} jumps   {inward:,} inward   "
                  f"norm {n}   width in ({tick//SCALE}.{tick%SCALE:012}, "
                  f"{(tick+1)//SCALE}.{(tick+1)%SCALE:012})", flush=True)
            if opt.out or opt.span_checker:
                output = (opt.out or folder)/f"{name}.json"
                raw = (HERE/"k40.json").read_bytes() if name == "T" else (
                    json.dumps(doc, separators=(",", ":"))+"\n").encode()
                with output.open("xb") as f:
                    f.write(raw)
                if opt.span_checker:
                    check_external(opt.span_checker.resolve(), output, doc, folder, True)


if __name__ == "__main__":
    main()
