"""Find the first two primes outside Tinsman's line from which we can reach the rim.

Take the 386 short intervals from below.txt. To reconstruct them from the
deposited chain use --extract DIRECTORY PROGRAM. The separation check on
the chain itself is a separate prerequisite. So is the long walk.
"""

from __future__ import annotations

import argparse
from collections import Counter
from hashlib import sha256
import importlib.util
import json
from pathlib import Path
import subprocess

from check import SMALL, authenticate, plan, require

HERE = Path(__file__).resolve().parent
file = HERE.parent / "direct-walk" / "verify.py"
spec = importlib.util.spec_from_file_location("annular_walk", file)
verify = importlib.util.module_from_spec(spec)
spec.loader.exec_module(verify)
prime, norm = verify.prime, verify.norm

FIRST = 39436262, 53289077
SECOND = 39436265, 53289076
THRESHOLD = 66294378**2
LIMIT = 66294379**2
MARK = 66869528**2
DIGEST = "acb14aff1f2939e6186fcaa9ec2cb0aea0b07dd5ab9865a19ff5d1382166298a"
# Use all 112 displacements. No folding or clipping in this local search.
MOVES = [(a, b) for a in range(-6, 7) for b in range(-6, 7)
         if 0 < a*a + b*b <= 36]


def extract(directory: Path, program: Path):
    archive = directory / SMALL
    authenticate(archive)
    return subprocess.check_output([program.resolve(), archive], input=plan(archive, 36))


def cells(raw):
    """Inclusive intervals of the second coordinate, in the paper's octant."""
    prev = (0, 0)
    points = set()
    for row in raw.decode("ascii").splitlines():
        x, lo, hi = map(int, row.split())
        require(6 < x and x + 12 < lo <= hi and norm((x, hi)) <= LIMIT,
                "unexpected interval")
        require(x > prev[0] or (x == prev[0] and lo > prev[1] + 1),
                "intervals must be sorted, disjoint and maximal")
        require(len(points) + hi - lo + 1 <= 100000, "unexpected extent")
        points.update((x, y) for y in range(lo, hi+1))
        prev = x, hi
    return points


def components(starts, trace=None):
    """Close all short starts except the two witnesses under every possible jump."""
    queue = []
    seen = set()
    todo = set(starts)
    sizes = []
    for p in sorted(todo, key=norm):
        if p not in todo:
            continue
        require(p not in seen, "lost start")
        seen.add(p)
        q = [p]
        for x, y in q:
            # The whole disk of radius six at a visited point is off both axes.
            require(6 < x and x + 12 < y, "search too close to an octant boundary")
            require(norm((x, y)) < MARK, "can reach the outer collar")
            require((x, y) not in (FIRST, SECOND), "joined the long crossing")
            todo.discard((x, y))
            for u, v in MOVES:
                a, b = x + u, y + v
                if (a+b) % 2 == 0:
                    continue  # even norm greater than two
                if (a, b) in seen:
                    continue
                seen.add((a, b))
                require(len(seen) <= 3_000_000, "unexpected extent")
                if prime(norm((a, b))):
                    q.append((a, b))
        queue.extend(q)
        info = len(q), sum(s in starts for s in q), min(map(norm, q)), max(map(norm, q))
        sizes.append(info)
        if trace is not None:
            trace.update((s, info) for s in q if s in starts)
    require(not todo, "lost a seed")
    return queue, sizes


def tally(points):
    return [sum(norm(p) < norm(FIRST) for p in points),
            sum(norm(p) <= THRESHOLD for p in points),
            sum(norm(p) <= norm(SECOND) for p in points), len(points)]


def choices(seeds, trace):
    """The union of the three outside start lists, in order of distance."""
    r = 66294371
    rows = [p for p in sorted(seeds, key=norm) if r*r <= norm(p) <= LIMIT]
    lines = ["x,y,component_size,largest_norm"]
    for x, y in rows:
        # These two primes have a route to the rim. We do not report their component.
        if (x, y) in {FIRST, SECOND}:
            lines.append(f"{x},{y},,")
        else:
            size, count, lo, hi = trace[x, y]
            require(lo <= norm((x,y)) <= hi < MARK and 0 < count <= size, "wrong component")
            lines.append(f"{x},{y},{size},{hi}")
    stats = []
    for t in (r, r+1, r+2):
        available = [p for p in rows if t*t <= norm(p) <= (t+6)**2]
        stats.append({"width": 66869534-t, "outside": len(available),
                      "starts": [p for p in available if p in {FIRST, SECOND}]})
    return "\n".join(lines) + "\n", stats


def recalculate(raw):
    require(sha256(raw).hexdigest() == DIGEST, "changed interval file")
    outside = cells(raw)
    seeds = {p for p in outside if prime(norm(p))}
    require(FIRST in seeds and SECOND in seeds, "missing a witness")
    require(norm(FIRST) < THRESHOLD < norm(SECOND) < LIMIT < MARK, "wrong order")
    other = seeds.difference({FIRST, SECOND})
    trace = {}
    closed, parts = components(other, trace)
    require(trace.keys() == other, "missing component")
    csv, stats = choices(seeds, trace)
    # A canonical digest allows an independent flood fill in a different order.
    h = sha256()
    for x, y in sorted(closed):
        h.update(f"{x} {y}\n".encode("ascii"))
    return csv, {
        "through": ["strictly below the first", "through 66294378^2",
                    "through the second", "through 66294379^2"],
        "intervals": len(raw.splitlines()), "cells": tally(outside), "primes": tally(seeds),
        "first": [*FIRST, norm(FIRST)], "second": [*SECOND, norm(SECOND)],
        "least_outside": list(min(seeds, key=norm)),
        "other_seeds": len(other), "components": len(parts),
        "primes_in_components": len(closed),
        "max_norm_in_components": max(map(norm, closed)),
        "component_sizes": sorted(Counter(t[0] for t in parts).items()),
        "largest": list(max(parts)), "components_sha256": h.hexdigest(), "collars": stats,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--extract", nargs=2, type=Path, metavar=("DIRECTORY", "PROGRAM"))
    args = parser.parse_args()
    raw = (HERE / "below.txt").read_bytes()
    if args.extract:
        require(extract(*args.extract) == raw, "different outside intervals")
        print("Recovered the outside intervals from the original chain.", flush=True)
    csv, report = recalculate(raw)
    require(csv == (HERE / "starts.csv").read_text(), "different starting primes")
    report = json.dumps(report, indent=2) + "\n"
    require(report == (HERE / "below.json").read_text(), "different search result")
    print(report, end="")
    print("Also check the K=36 curve with check.py, and the walk with ../direct-walk/inlet.py.")


if __name__ == "__main__":
    main()
