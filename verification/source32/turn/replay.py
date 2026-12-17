# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the two isolated primes and all shortest walks from E to Z at K=34."""

import argparse
from array import array
from collections import Counter
import csv
import json
from math import gcd, isqrt, prod
from pathlib import Path

HERE = Path(__file__).resolve().parent
E = (3587889, 24023000)
K, R = 34, 24289458
# All points from here on are offsets from E. The axes are millions of units away.
START = (0, 0)
Z = (-48, -54)
PAIR = ((8, 0), (9, -3))
C = isqrt(K)
JUMPS = [(x, y) for x in range(-C, C+1) for y in range(-C, C+1)
         if 0 < x*x + y*y <= K]


def require(ok, message):
    if not ok:
        raise ValueError(message)


def norm(point):
    x, y = point
    return (E[0]+x)**2 + (E[1]+y)**2


def neighbours(point):
    x, y = point
    for dx, dy in JUMPS:
        yield x+dx, y+dy


def read_sites(path, pair=False):
    """Check the stated norms and nontrivial divisors before using the table."""
    labels, primes = {}, set()
    expected = ["x", "y", "norm"] + ([] if pair else ["d", "ways"]) + ["divisor"]
    with path.open(encoding="ascii", newline="") as stream:
        rows = csv.reader(stream, strict=True)
        require(next(rows, []) == expected, "wrong column names")
        for row in rows:
            require(len(row) == len(expected), "wrong row size")
            x, y, n, *label, divisor = map(int, row)
            p = x, y
            require(max(abs(x), abs(y)) <= 43*C, f"coordinate too large at {p}")
            require(p not in labels and norm(p) == n, f"duplicate point or wrong norm at {p}")
            labels[p] = tuple(label)
            if divisor == 0:
                primes.add(p)
            else:
                require(1 < divisor < n and n % divisor == 0, f"bad divisor at {p}")
    require(len(labels) == (146 if pair else 7031), "wrong number of sites")
    return labels, primes


def verify_primes(points):
    """Exact trial division for all the proposed primes in one gcd."""
    norms = [norm(p) for p in points]
    require(norms, "no primes")
    limit = isqrt(max(norms))
    require(min(norms) > limit, "trial range includes a proposed prime")
    sieve = bytearray(b"\1") * (limit+1)
    for d in range(2, isqrt(limit)+1):
        if sieve[d]:
            sieve[d*d::d] = bytes(1 + (limit-d*d)//d)
    divisors = array("I", (i for i in range(2, limit+1) if sieve[i]))
    # Reduce after each block. The final gcd is unchanged.
    product, residue = prod(norms), 1
    for j in range(0, len(divisors), 512):
        residue = residue * prod(divisors[j:j+512]) % product
    require(gcd(product, residue) == 1, "a claimed prime is composite")


def pair_check(sites, primes):
    first, second = PAIR
    both_disks = set(PAIR).union(*map(neighbours, PAIR))
    require(second in neighbours(first) and primes == set(PAIR), "wrong pair")
    require(sites.keys() == both_disks, "missing a possible landing near the pair")
    threshold = R**2 + K - isqrt(4*K*R**2)
    require(norm(second) < norm(START) < threshold <= norm(first) <= R**2,
            "wrong radial order")


def distances(sites, primes):
    """No radius, octant or tile test. Try every displacement out to depth 43."""
    require(START in primes and len(JUMPS) == 108, "wrong start or jump set")
    distance, visits = {START: 0}, Counter({START: 1})
    tried, frontier = set(), {START}
    for d in range(1, 44):
        following = set()
        for p in frontier:
            for q in neighbours(p):
                tried.add(q)
                if q not in primes:
                    continue
                if q not in distance:
                    distance[q] = d
                    following.add(q)
                if distance[q] == d:
                    visits[q] += visits[p]
        frontier = following
    require(sites.keys() == tried, "incomplete search or untested rows")
    require(primes == distance.keys(), "wrong reached set")
    for p, label in sites.items():
        require(label == (distance.get(p, -1), visits[p]), f"wrong distance or count at {p}")
    require(distance.get(Z) == 43 and visits[Z] == 720, "wrong result at Z")
    return distance, visits


def in_right(point):
    # Tile (14015,93839), side 256, plus five on each side. All queried
    # points are well inside the octant. The annulus clips the outer edge.
    x, y = point
    return -54 <= x <= 212 and -221 <= y <= 45 and 101**2 <= norm(point) <= R**2


def local_component(sites, primes):
    """Allow every move in the right halo. There is no limit on walk length."""
    seen = {START}
    frontier = {START}
    depth = -1
    while frontier:
        following = set()
        for p in frontier:
            for q in neighbours(p):
                if not in_right(q):
                    continue
                require(q in sites, f"missing neighbour of {p}")
                if q in primes and q not in seen:
                    following.add(q)
        seen.update(following)
        frontier = following
        depth += 1
    owned = {p for p in seen if -49 <= p[0] < 207 and -216 <= p[1] < 40}
    require(in_right(Z) and Z not in seen, "the right halo unexpectedly connects E and Z")
    require((len(seen), len(owned), depth) == (184, 180, 34), "wrong local component")
    return seen


def shortest_layers(distance, visits):
    """Retain only points belonging to a shortest path ending at Z."""
    layers = [[Z]]
    for d in reversed(range(43)):
        layer = {p for q in layers[-1] for p in neighbours(q) if distance.get(p) == d}
        layers.append(sorted(layer))
    layers.reverse()
    require(sum(map(len, layers)) == 60, "wrong number of shortest-path sites")
    # A second count, running backwards. Prefixes and suffixes at each
    # point can be paired freely because their distance levels are disjoint.
    suffix = {Z: 1}
    for d in reversed(range(43)):
        suffix = {p: sum(suffix.get(q, 0) for q in neighbours(p)) for p in layers[d]}
        require(sum(visits[p] * suffix[p] for p in layers[d]) == visits[Z],
                f"path total differs at level {d}")
        if d == 34:
            require(visits[-54, -42] == 120 and suffix.get((-54, -42)) == 6,
                    "wrong number of prefixes or suffixes at the exit")
    for d, layer in enumerate(layers):
        require(all(in_right(p) == (d < 35 or d > 41) for p in layer),
                f"wrong halo membership at level {d}")
    for d, p in [(34, (-54, -42)), (35, (-59, -39)), (41, (-57, -55)), (42, (-52, -58))]:
        require(layers[d] == [p], f"multiple choices at level {d}")
    return layers


def outside(distance):
    # Group by least distance from E. This time keep *all* the primes on
    # each level, including those on no shortest walk to Z.
    west = [max(x for (x, _), level in distance.items() if level == d)
            for d in range(35, 42)]
    require(west == [-59, -61, -65, -66, -64, -59, -57], "wrong rightmost points")
    require(all(x < -54 for x in west), "a landing in the halo")
    return west


def replay(folder=HERE):
    pair_sites, pair_primes = read_sites(folder/"pair34.csv", pair=True)
    sites, primes = read_sites(folder/"landings.csv")
    require(len(primes) == 261 and len(pair_primes) == 2, "wrong number of primes")
    verify_primes(pair_primes | primes)
    pair_check(pair_sites, pair_primes)
    distance, visits = distances(sites, primes)
    local = local_component(sites, primes)
    layers = shortest_layers(distance, visits)
    require(max(primes, key=norm) == START, "a reached prime lies beyond E")
    require(all(-310 <= x <= 212 and -221 <= y <= 45 and 101**2 <= norm((x, y)) <= R**2
                for x, y in primes), "a point left the two halos")
    return dict(E=E, Z=Z, K=K, ways=visits[Z], layers=layers, pair=PAIR,
                reached=sorted(primes), local=sorted(local), rightmost=outside(distance))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--draw-data", type=Path, help="new JSON file for the drawing")
    args = parser.parse_args()
    result = replay()
    if args.draw_data:
        with args.draw_data.open("x", encoding="ascii") as out:
            json.dump(result, out, separators=(",", ":"))
            out.write("\n")
    print("PASS Two primes in one component. All 144 other possible landings are composite.")
    print("PASS Right halo alone. 184 primes in the component of E, 180 owned. Z is absent.")
    print("PASS Full plane. 7,031 sites tested, 261 primes reached in at most 43 jumps.")
    print("PASS Every walk goes at least 17 units left of the fence. Seven consecutive landings outside.")
    print("PASS Exactly 720 shortest walks to Z. Each takes 43 jumps, outside the right halo at steps 35 through 41.")


if __name__ == "__main__":
    main()
