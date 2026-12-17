# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Recover the whole component of the prime eight units to the left of J."""

from argparse import ArgumentParser
from collections import deque
from decimal import Decimal, localcontext
from functools import cache
import json
from math import isqrt, prod
from pathlib import Path
import re


J = (98_423_873, 849_525_442)
W = (J[0] - 8, J[1])
L = (J[0] + 14, J[1] - 2)
H = (J[0] + 20, J[1] - 4)
C = (J[0] - 34, J[1] - 26)
A = (J[0] - 19, J[1] - 1)
B = (J[0] - 14, J[1] - 2)
TIP = {B, (J[0] - 10, J[1] - 4), W}
K = 40
R = 855_208_012
FIRST = 855_207_972
BASE = 855_000_001


def require(ok, message):
    if not ok:
        raise ValueError(message)


def norm(p):
    return p[0]**2 + p[1]**2


def delta(p, q=J):
    return p[0] - q[0], p[1] - q[1]


def inner(p, r):
    return r**2 <= norm(p) <= min(R**2, r**2 + K + isqrt(4*K*r*r))


def outer(p):
    return R**2 + K - isqrt(4*K*R*R) <= norm(p) <= R**2


def last_circle(p):
    n = norm(p)
    return isqrt(n + K + isqrt(4*K*n))


def prime_certificates():
    """Use the Lucas witnesses as data only. Recheck each one in Python."""
    pattern = re.compile(
        r"^private def p(\d+) := certify (\d+) (\d+)\s*\[([p\d, ]*)\] rfl$",
        re.MULTILINE,
    )
    proved = set()
    for name in ["Neighbor.lean", "PeakPair.lean"]:
        file = Path(__file__).resolve().parents[1] / "TileOp" / name
        for label, number, base, body in pattern.findall(file.read_text()):
            n, a = int(number), int(base)
            require(str(n) == label and 1 <= a < n, "invalid witness")
            factors = [int(s.removeprefix("p")) for s in body.split(", ")] if body else []
            require(prod(factors) == n - 1 and proved.issuperset(factors), "invalid factors")
            require(pow(a, n - 1, n) == 1, "failed congruence")
            require(all(pow(a, (n - 1)//q, n) != 1 for q in set(factors)), "short order")
            proved.add(n)
    return proved


def disk(p):
    """Walk through integer columns, with both endpoints included."""
    for dx in range(-isqrt(K), isqrt(K) + 1):
        h = isqrt(K - dx*dx)
        for dy in range(-h, h + 1):
            yield p[0] + dx, p[1] + dy


def recover(proved):
    """Start at W without an annulus, a bounding box or a list of neighbors."""
    @cache
    def occupied(p):
        n = norm(p)
        require(p[0] and p[1] and n > 2, "unexpected axis or small norm")
        if n % 2 == 0 or pow(2, n - 1, n) != 1:
            return False
        require(n in proved, f"unaccounted survivor at {p}")
        return True

    require(occupied(W), "W is missing")
    queue = deque([W])
    inspected, graph, distance = set(), {}, {W: 0}
    while queue:
        p = queue.popleft()
        graph[p] = set()
        for q in disk(p):
            inspected.add(q)
            if q == p or not occupied(q):
                continue
            graph[p].add(q)
            if q not in distance:
                distance[q] = distance[p] + 1
                queue.append(q)
    require(all(p in graph[q] for p in graph for q in graph[p]), "asymmetric graph")
    return inspected, graph, distance


def shortest(graph, distance, p):
    """To get there in time, the distance must go down on every jump."""
    if p == W:
        yield [W]
        return
    for q in sorted(graph[p]):
        if distance[q] + 1 == distance[p]:
            for rest in shortest(graph, distance, q):
                yield [p, *rest]


def check():
    proved = prime_certificates()
    require(all(norm(p) in proved for p in (H, W, L, J)), "uncertified landmark")
    inspected, graph, distance = recover(proved)
    points = sorted(graph, key=norm)
    links = [(p, q) for p in points for q in sorted(graph[p]) if p < q]
    require((len(points), len(links), len(inspected)) == (24, 49, 981), "wrong census")
    require(points[0] == C and points[-1] == W, "wrong extreme")
    require(all(0 < x < y and FIRST**2 <= norm((x, y)) <= R**2 for x, y in points),
            "component leaves the clipped annulus")
    require([p for p in points if outer(p)] == [W], "wrong outer marks")
    for r in [BASE, FIRST - 1]:
        require(not any(inner(p, r) for p in points), f"unexpected start at {r}")
    require([p for p in points if inner(p, FIRST)] == [C], "wrong first inner mark")
    for r in range(FIRST, isqrt(norm(W)) + 1):
        # Only the part of the component outside the new inner circle survives.
        reached = {p for p in points if inner(p, r)}
        queue = deque(reached)
        while queue:
            for q in graph[queue.popleft()] - reached:
                if norm(q) >= r*r:
                    reached.add(q)
                    queue.append(q)
        require(W in reached, f"missed W at {r}")
    routes = list(shortest(graph, distance, C))
    require(len(routes) == 4 and all(len(r) == 9 for r in routes), "wrong shortest walks")
    entries = [(p, q) for p in points if p not in TIP for q in graph[p] & TIP]
    require(entries == [(A, B)], "wrong entrance")
    require(norm(A) - norm(B) == 714_812_316 and norm(delta(A, B)) == 26, "wrong drop")
    require(all(p not in graph for p in (H, L, J)), "unexpected attachment")
    require(norm(H) < norm(W) < norm(L) < norm(J), "wrong radial order")
    require([last_circle(p) for p in (H, W, L, J)] == [R-1, R, R+1, R+1], "wrong marks")
    return points, links, inspected, routes, distance


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="write a new JSON file for plotting")
    args = parser.parse_args()
    points, links, inspected, routes, distance = check()
    print(f"PASS {len(points)} primes, {len(links)} edges, {len(inspected)} lattice sites")
    print(f"PASS no start at {BASE} or {FIRST-1}. At {FIRST} the only start is {C}.")
    print(f"PASS W is the only finish in its component. At outer radius {R} it can finish exactly for")
    print(f"     integer inner radii {FIRST} through {isqrt(norm(W))}.")
    print(f"PASS {len(routes)} shortest walks of {len(routes[0])-1} jumps in offsets from J")
    for path in routes:
        print([delta(p) for p in path])
    print(f"PASS every walk from C to W must jump from {delta(A)} to {delta(B)}.")
    with localcontext() as ctx:
        ctx.prec = 32
        for name, p in zip("HWLJ", (H, W, L, J)):
            print(name, p, "norm", norm(p), "last outer radius",
                  Decimal(norm(p)).sqrt() + Decimal(K).sqrt())
        print("First inner contact", Decimal(norm(C)).sqrt() - Decimal(K).sqrt())
        print("Inward step", Decimal(norm(A)).sqrt() - Decimal(norm(B)).sqrt())
    if args.save:
        data = dict(
            K=K, outer_radius=R, first_inner=FIRST, origin=J,
            marks={name: delta(p) for name, p in zip("CHWLJ", (C, H, W, L, J))},
            vertices=[dict(offset=delta(p), norm=norm(p), jumps_to_W=distance[p])
                      for p in points],
            edges=[(delta(p), delta(q)) for p, q in links],
            disks=sorted(map(delta, inspected)),
            path=list(map(delta, routes[0])),
            shortest_paths=[list(map(delta, path)) for path in routes],
            forced_step=[delta(A), delta(B)],
            last_three=sorted(map(delta, TIP)),
        )
        with args.save.open("x") as stream:
            json.dump(data, stream, indent=2)
            stream.write("\n")


if __name__ == "__main__":
    main()
