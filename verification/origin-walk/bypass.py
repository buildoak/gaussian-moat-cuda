"""What if we insist on keeping the dots on each side of a bad landing?

Use the full Gaussian prime graph. There is no corridor. Go 56 jumps
from the takeoff and 67 backwards from each proposed destination. For
a separate count go all the way forward and keep only optimal edges.
"""
from __future__ import annotations

import argparse
from collections import deque
from functools import cache
import json
from math import prod
from pathlib import Path

from verify import prime, require

S = (10_618_164, 18_503_179)
X = (10_618_165, 18_503_182)
A = (10_618_161, 18_503_186)
B = (10_618_162, 18_503_185)
TARGETS = (A, B)
M = (10_618_331, 18_503_220)
LIMIT = 123
FIRST = 56
DELTAS = tuple((i, j) for i in range(-6, 7) for j in range(-6, 7)
               if 0 < i*i + j*j <= 36)
RECORD = Path(__file__).with_name("bypass.json")


def square(p):
    x, y = p
    return x*x + y*y


def delta(p, q):
    return (p[0] - q[0], p[1] - q[1])


@cache
def admissible(t):
    # Fail rather than applying the off-axis test on an axis.
    require(t[0] > 0 and t[1] > 0, "axis in the search")
    return prime(square(t))


@cache
def neighbours(p):
    x, y = p
    return tuple(t for i, j in DELTAS if admissible(t := (x+i, y+j)))


def ball(start, radius, edges=neighbours):
    """Breadth first. Dots at the final distance need no outgoing edges."""
    queue = deque([start])
    depth, ways = {start: 0}, {start: 1}
    while queue:
        p = queue.popleft()
        n = depth[p] + 1
        if n > radius:
            break
        for q in edges(p):
            if q not in depth:
                depth[q], ways[q] = n, 0
                queue.append(q)
            if depth[q] == n:
                ways[q] += ways[p]
    return depth, ways


def meet():
    d, g = ball(S, FIRST)
    counts, points = [], set()
    for goal in TARGETS:
        e, f = ball(goal, LIMIT-FIRST)
        shared = d.keys() & e.keys()
        require(shared == {M}, "a different meeting")
        require(d[M] == FIRST and e[M] == LIMIT-FIRST, "a shorter way")
        counts.append([g[M], f[M]])
        points.update(e)
    require(counts[0] == counts[1], "counts at the two ends differ")
    return [len(d), len(points)], counts[0]


def marked(depth, goal, edges=neighbours):
    """Work backwards from a finish using only jumps between consecutive layers."""
    stops = [set() for _ in range(depth[goal]+1)]
    stops[-1].add(goal)
    for j in reversed(range(len(stops)-1)):
        stops[j] = {p for q in stops[j+1] for p in edges(q) if depth.get(p) == j}
    return [sorted(row) for row in stops]


def compute():
    require(len(DELTAS) == 112 and admissible(S), "takeoff")
    require(square(X) == 8_709_317 * 52_255_897 and not admissible(X), "false prime")
    require(set(neighbours(X)) == {S, A, B}, "neighbours of the composite")
    require(neighbours(S) == ((10_618_168, 18_503_175),), "only jump from S")
    sizes, counts = meet()
    depth, ways = ball(S, LIMIT)
    for t in TARGETS:
        require(depth[t] == LIMIT and ways[t] == prod(counts), "two counts disagree")
    first, second = [marked(depth, t) for t in TARGETS]
    require(first[:-1] == second[:-1], "ends see different routes")
    layers = first[:-1] + [list(TARGETS)]
    require(layers[FIRST] == [M] and len(layers[-2]) == 1, "missing compulsory dot")
    points = [p for layer in layers for p in layer]
    index = {p: i for i, p in enumerate(points)}
    require(len(index) == len(points), "repeated dot")
    links = [sorted(index[q] for q in neighbours(p)
                    if q in index and depth[q] == depth[p]+1) for p in points]
    # Between successive compulsory dots the choices are independent.
    # Count the alternatives by actual enumeration on these short stretches.
    fixed = [k for k, row in enumerate(first) if len(row) == 1]

    def options(i, j):
        if i == j:
            return 1
        require(i < j and links[i], "wrong order")
        return sum(options(k, j) for k in links[i])

    parts = [[i, j, options(index[first[i][0]], index[first[j][0]])]
             for i, j in zip(fixed, fixed[1:]) if j-i > 1]
    total = prod(n for _, _, n in parts)
    require(total == ways[A] == ways[B] == 4_245_696_000, "stretch product")
    require(len(parts) == 16 and all(n > 1 for _, _, n in parts), "choice count")
    return dict(start=S, rejected=X, ends=TARGETS, limit=LIMIT, split=FIRST,
                meeting=M, sizes=sizes, counts=counts, per_end=total,
                visited=len(depth), fixed=fixed, choices=parts,
                xy=[delta(t, S) for t in points], layer=[depth[t] for t in points],
                links=links)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, help="write a fresh record instead of comparing")
    args = parser.parse_args()
    result = compute()
    export = (json.dumps(result, separators=(",", ":")) + "\n").encode()
    if args.out:
        with args.out.open("xb") as f:
            f.write(export)
    else:
        require(RECORD.read_bytes() == export, "drawing data differ")
    print("Trying all", len(DELTAS), "jumps gives S, A and B around the false landing.")
    print("Primes in the two searches, combining the two finishes", result["sizes"])
    print("Only meeting", M, "at", FIRST, "+", LIMIT-FIRST, "jumps")
    print(*result["counts"], "ways in the two halves. Product per finish", result["per_end"])
    print("A separate forward search visited", result["visited"], "primes.")
    print("Independent choices", [n for i, j, n in result["choices"]])
    print("Primes on at least one shortest walk to either end", len(result["xy"]))


if __name__ == "__main__":
    main()
