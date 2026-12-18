# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""How many of Figure 17's thirty primes does the impala need?

Coordinates are offsets from ORIGIN. Only the original P6 can lose sites.
All searches between the two representatives use the whole Gaussian plane.
"""

from collections import Counter, deque
from functools import cache
from itertools import combinations, pairwise, product
from math import gcd, prod
from pathlib import Path
import argparse
import json
import sys

ORIGIN = (20_000_000, 70_206_976)
START, GOAL = (-1, 38), (3, 74)
LETTERS = {
    "A": (-3, 66), "B": (-4, 63), "C": (1, 60), "D": (2, 67),
    "E": (3, 66), "F": (3, 62), "G": (4, 63), "H": (6, 59),
    "I": (-5, 70),
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


# 1. Decide each local lattice site by integer arithmetic.

def factors(n):
    if n == 1:
        return []
    d = divisor(n)
    if d is None:
        return [n]
    return factors(d) + factors(n // d)


@cache
def divisor(n):
    """Return a proper divisor, or None after proving primality."""
    require(n >= 2, "invalid norm or factor")
    if n == 2:
        return None
    if n % 2 == 0:
        return 2

    # A base-2 pass only tells us to try a Lucas proof. Exhibit an element
    # of order n-1 modulo n. Its powers exhaust all nonzero residues, so
    # every one is invertible. Prove the prime factors of n-1 recursively.
    if pow(2, n - 1, n) == 1:
        fs = factors(n - 1)
        require(prod(fs) == n - 1, "incomplete factorization")
        for a in range(2, min(128, n)):
            if pow(a, n - 1, n) == 1 and all(
                pow(a, (n - 1) // q, n) != 1 for q in set(fs)
            ):
                return None

    # Trial division and Pollard's rho only suggest divisors. If neither
    # search yields a witness, stop without classifying this number.
    for d in range(3, min(100, n), 2):
        if n % d == 0:
            return d
    for c in range(1, 11):
        x = y = 2
        for _ in range(20_000):
            x = (x*x + c) % n
            y = (y*y + c) % n
            y = (y*y + c) % n
            d = gcd(x - y, n)
            if d == n:
                break
            if 1 < d < n and n % d == 0:
                return d
    raise ValueError(f"no primality or compositeness witness for {n}")


def norm(p):
    x, y = p[0] + ORIGIN[0], p[1] + ORIGIN[1]
    require(x != 0 and y != 0, "an axis requires a different prime test")
    return x*x + y*y


# 2. A finite search can answer an unrestricted question.

def landings(p):
    """Every different integer point at distance at most six."""
    x, y = p
    for dx in range(-6, 7):
        for dy in range(-6, 7):
            if 0 < dx*dx + dy*dy <= 36:
                yield x + dx, y + dy


def search(start, occupied, *, deleted=(), depth=None):
    """Keep every predecessor that reaches a point at its earliest time."""
    require(start not in deleted and occupied(start), "missing start")
    dist, prev = {start: 0}, {start: []}
    queue = deque([start])
    while queue:
        p = queue.popleft()
        if dist[p] == depth:
            continue
        for q in landings(p):
            if q in deleted or not occupied(q):
                continue
            if q not in dist:
                dist[q], prev[q] = dist[p] + 1, []
                queue.append(q)
            if dist[q] == dist[p] + 1:
                prev[q].append(p)
    return dist, prev


def shortest(prev, p, start=START):
    if p == start:
        yield (start,)
    for q in prev[p]:
        for path in shortest(prev, q, start):
            yield (*path, p)


def trap(cut, occupied):
    """Explore from the goal until the queue empties, with no depth limit."""
    deleted = {LETTERS[k] for k in cut}
    dist, _ = search(GOAL, occupied, deleted=deleted)
    require(START not in dist, f"{cut} allows a detour")
    # Recheck the entire boundary with the deleted points put back.
    exits = {q for p in dist for q in landings(p) if q not in dist and occupied(q)}
    require(exits == deleted, f"wrong boundary for {cut}")
    return sorted(dist)


# 3. Define the thirty points before any deletion and check the numbering.

def order(p):
    return p[1], p[0]


def shared_ports(occupied):
    strip = {(x, y) for x in range(-6, 7) for y in range(-6, 263)}
    require(all(73_000_000**2 <= norm(p) <= 73_008_192**2 for p in strip),
            "annular clipping would change the strip")
    unseen = set(filter(occupied, strip))
    ports = []
    while unseen:
        group, _ = search(min(unseen, key=order), unseen.__contains__)
        ports.append(sorted(group, key=order))
        unseen.difference_update(group)
    require(len(ports) == 16 and [len(p) for p in ports[4:7]] == [5, 30, 1],
            "unexpected shared ports")
    require(ports[4][0] == START and ports[6][0] == GOAL, "wrong endpoints")
    return ports


def compare_captures(ports):
    """Read the two device captures only to compare with the direct result."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[4]))
    try:
        from formal.farm import table
    finally:
        sys.path.pop(0)
    for spec, face, expected in [(table.T, "right", [5, 5, 746]),
                                 (table.U, "left", [301, 174, 174])]:
        tile = table.read(spec)
        points = []
        for i in range(len(tile["prime_pos"])):
            x, y = table.point(tile, i)
            points.append((x - ORIGIN[0], y - ORIGIN[1]))
        data = tile["faces"][table.FACES.index(face)]
        roots = dict(zip(data["indices"], data["roots"], strict=True))
        indices = [i for i, (x, y) in enumerate(points) if -6 <= x <= 6 and -6 <= y <= 262]
        require(data["indices"] == indices, f"{spec.name} strip index mismatch")
        actual, halo = [], []
        for y, x, i, _ in sorted(data["representatives"]):
            group = [points[j] for j in indices if roots[j] == roots[i]]
            require(points[i] == (x, y) == min(group, key=order), "wrong representative")
            actual.append(sorted(group, key=order))
            halo.append(tile["halo_roots"][i])
        require(actual == ports and halo[4:7] == expected, f"{spec.name} capture mismatch")


# 4. Record every P6 point touched by each shortest walk.

def footprints(walks, p6):
    touched = [p6.intersection(w) for w in walks]
    require(set().union(*touched) == set(LETTERS.values()), "unexpected P6 footprint")
    counts = Counter("".join(k for k, p in LETTERS.items() if p in s) for s in touched)
    return dict(sorted(counts.items()))


def minimal(family):
    """Keep just the inclusion-minimal sets, written in alphabetical order."""
    names = ["".join(sorted(s)) for s in family if not any(t < s for t in family)]
    return sorted(names, key=lambda name: (len(name), name))


def count_walks(keep):
    """Number of shortest walks when the letters in keep are available."""
    a, b, c, d, e, f, g, h, i = (int(k in keep) for k in LETTERS)
    return 8 * (a*(d + e)*(3 + b + i) + b*c*(f + 2*g + 2*h))


def patterns(counts):
    """Find the minimal supports and all minimal sets hitting every support."""
    supports = minimal([set(name) for name in counts])
    require(supports == ["AD", "AE", "BCF", "BCG", "BCH"], "unexpected supports")
    active = sorted(set("".join(supports)))
    failed, successes = [], 0
    for size in range(len(active) + 1):
        for subset in combinations(active, size):
            keep = set(subset)
            survives = any(set(name) <= keep for name in supports)
            if survives:
                successes += 1
            else:
                failed.append(set(active) - keep)
            # I can add shortest walks. Check both states for every case.
            for available in (keep, keep | {"I"}):
                n = sum(v for name, v in counts.items() if set(name) <= available)
                require(n == count_walks(available) and (n > 0) == survives, "wrong count rule")
    require((successes, len(failed)) == (131, 125), "wrong truth table")
    return supports, minimal(failed), successes


def meet_at_the_representative(r, occupied, dist, prev, free_paths):
    """Pay for a particular meeting place. Two BFS runs, one from each end."""
    c, h, j = LETTERS["C"], LETTERS["H"], (4, 55)
    require(r == (1, 54) and dist[r] == 13, "wrong representative or distance")
    neighbours = [a for a in landings(r) if occupied(a)]
    require(set(neighbours) == {c, j} and j in set(landings(c)), "expected the triangle")
    require(all(r not in w for w in free_paths), "a shortest walk visits the representative")
    back, parents = search(GOAL, occupied, depth=8)
    require(back[r] == 8, "wrong return distance")
    beginnings = sorted(shortest(prev, r))
    endings = sorted(w[::-1] for w in shortest(parents, r, GOAL))
    trips = sorted(u[:-1] + v for u, v in product(beginnings, endings))
    require((len(beginnings), len(endings), len(set(trips))) == (2, 28, 56),
            "unexpected number of trips")
    simple = 0
    reduced = []
    for w in trips:
        require(len(w) == 22 and w[12:14] == (c, r), "unexpected meeting time")
        if w[14] == c:
            require(len(set(w)) == 21, "unexpected extra repetition")
        else:
            require(w[14:16] == (j, h) and len(set(w)) == 22, "unexpected detour")
            simple += 1
        after = w[:13] + w[15:]
        require(after in free_paths, "missing two-jump saving")
        reduced.append(free_paths.index(after))
    require(Counter(reduced) == Counter({idx: 1 + int(h in w)
            for idx, w in enumerate(free_paths) if c in w}), "wrong shortcut multiplicities")
    # Number the landings from 1. Keep the start and the goal fixed.
    targets = set(free_paths)
    for w in trips:
        pairs = [(i, k) for i, k in combinations(range(1, 21), 2)
                 if w[:i] + w[i+1:k] + w[k+1:] in targets]
        expected = [(12, 13), (13, 14)] if w[14] == c else [(13, 14)]
        require(pairs == expected, "unexpected way of crossing out two lines")
    require(simple == 16, "wrong number of simple paths")
    return dict(r=r, j=j, neighbours=neighbours, trips=trips, reduced=reduced)


def check():
    """Return JSON-compatible data for the figure, with relative coordinates."""
    @cache
    def occupied(p):
        n = norm(p)
        d = divisor(n)
        require(d is None or (1 < d < n and n % d == 0), "wrong norm divisor")
        return d is None

    ports = shared_ports(occupied)
    compare_captures(ports)
    dist, prev = search(START, occupied, depth=19)
    require(dist.get(GOAL) == 19, "unexpected minimum jump count")
    paths = sorted(shortest(prev, GOAL))
    require(len(paths) == len(set(paths)) == 120, "wrong shortest walk count")
    meeting = meet_at_the_representative(ports[5][0], occupied, dist, prev, paths)
    edges = sorted({edge for w in paths for edge in pairwise(w)})
    layers = [sorted({w[i] for w in paths}) for i in range(20)]
    require((sum(map(len, layers)), len(edges)) == (33, 46), "wrong shortest walk graph")

    # Every walk meets at step 9 and again at step 15. Count the choices
    # on the three pieces and verify that every combination actually occurs.
    require(layers[9] == [(-13, 62)] and layers[15] == [(12, 67)], "wrong meeting points")
    pieces = [sorted({w[a:b+1] for w in paths}) for a, b in [(0, 9), (9, 15), (15, 19)]]
    require(list(map(len, pieces)) == [2, 15, 4], "wrong number of pieces")
    require({p[:-1] + m + s[1:] for p, m, s in product(*pieces)} == set(paths),
            "the three choices are not independent")

    counts = footprints(paths, set(ports[5]))
    supports, cuts, successes = patterns(counts)
    by_support = dict.fromkeys(supports, 0)
    for name, times in counts.items():
        matches = [s for s in supports if set(s) <= set(name)]
        require(len(matches) == 1, "shortest walk needs a unique minimal support")
        by_support[matches[0]] += times
    traps = {cut: trap(cut, occupied) for cut in cuts}
    sizes = {cut: len(points) for cut, points in traps.items()}
    require(sizes == {"AB": 36, "AC": 35, "BDE": 34, "CDE": 33, "AFGH": 30, "DEFGH": 28},
            "unexpected goal components")
    # All failing patterns include one of the six verified cuts. Deleting
    # additional primes anywhere can only shrink the goal component.
    free = len(ports[5]) - len(set("".join(supports)))
    connected = successes * 2**free
    return dict(origin=ORIGIN, start=START, goal=GOAL, letters=LETTERS.copy(),
                ports=ports, p6=ports[5], walks=[list(w) for w in paths],
                layers=layers, edges=edges, pieces=pieces, counts=counts, meeting=meeting,
                supports=supports, by_support=by_support, traps=traps, reached=len(dist),
                inspected=occupied.cache_info().currsize,
                connected=connected, disconnected=2**len(ports[5]) - connected)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    output = cli.add_mutually_exclusive_group()
    output.add_argument("--json", action="store_true", help="print the complete checked data")
    output.add_argument("--write", action="store_true", help="refresh the input to the drawings")
    output.add_argument("--check", action="store_true", help="check the drawing data without writing")
    args = cli.parse_args()
    result = check()
    text = json.dumps(result, separators=(",", ":")) + "\n"
    path = Path(__file__).with_name("dots.json")
    if args.write:
        path.write_text(text)
    if args.check:
        require(path.read_text() == text, "drawing data differ from the computed walks")
    if args.json:
        print(text, end="")
        return
    print(f"Checked {result['inspected']:,} lattice sites. Both captures agree on all 16 ports.")
    print(f"Within 19 jumps the impala reaches {result['reached']} primes.")
    print("The goal first appears at 19. There are 2 × 15 × 4 = 120 shortest walks.")
    print("Through the representative it takes 13 + 8 jumps. There are 2 × 28 = 56 walks.")
    print("Exact P6 footprints and their counts")
    print("  " + ", ".join(f"{k} {v}" for k, v in result["counts"].items()))
    print("Minimal supports and how many of the 120 walks use each")
    print("  " + ", ".join(f"{k} {v}" for k, v in result["by_support"].items()))
    print("Minimal sets to remove and the number of primes left on the goal side")
    print("  " + ", ".join(f"{k} {len(v)}" for k, v in result["traps"].items()))
    print(f"{result['connected']:,} connected, {result['disconnected']:,} disconnected.")


if __name__ == "__main__":
    main()
