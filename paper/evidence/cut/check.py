"""The six Gaussian primes of §2.3. Only integer arithmetic and trial division."""

from __future__ import annotations

import argparse
from math import isqrt

Point = tuple[int, int]

# The cut runs from (4,000,000, 0) to (4,000,000, 4,000,000).
CENTRE = (4_000_000, 3_999_959)
P = (3_999_999, 3_999_964)
Q = (4_000_001, 3_999_964)
K = 26


def norm(z: Point) -> int:
    return z[0] ** 2 + z[1] ** 2


def distance_sq(a: Point, b: Point) -> int:
    return norm((a[0] - b[0], a[1] - b[1]))


def divisor(n: int) -> int:
    """Return a proper prime divisor, or n if n is prime."""
    if n < 2:
        raise ValueError("n must be at least two")
    if n % 2 == 0:
        return 2
    for d in range(3, isqrt(n) + 1, 2):
        if n % d == 0:
            return d
    return n


def check(verbose: bool = False) -> None:
    offsets = ((0, 0), (-1, 5), (1, 5), (4, 2), (0, -2), (-1, -3))
    group = {(CENTRE[0] + a, CENTRE[1] + b) for a, b in offsets}
    if not (len(group) == 6 and {P, Q} <= group):
        raise ValueError("wrong six points")
    if not (P[0] < CENTRE[0] < Q[0] and P[1] == Q[1] and 0 < P[1] < CENTRE[0]):
        raise ValueError("the jump must cross the cut")
    if distance_sq(P, Q) != 4 or min(norm(P), norm(Q)) <= 5_650_000**2:
        raise ValueError("wrong jump or radius")
    if any(distance_sq(z, CENTRE) > K or norm(z) <= K for z in group):
        raise ValueError("check the five spokes and the first jump from zero")

    # A jump of squared length at most 26 changes either coordinate by at most 5.
    # We therefore need only this box. No symmetry reduction or radial cutoff.
    h = isqrt(K)
    columns = range(min(x for x, y in group) - h, max(x for x, y in group) + h + 1)
    rows = range(min(y for x, y in group) - h, max(y for x, y in group) + h + 1)
    if 0 in columns or 0 in rows:
        raise ValueError("the off-axis test would be insufficient")
    inside = outside = 0
    for x in columns:
        for y in rows:
            z = (x, y)
            if all(distance_sq(z, w) > K for w in group):
                continue
            n = norm(z)
            d = divisor(n)
            if z in group:
                if d != n:
                    raise ValueError(f"{z} has a composite norm")
                inside += 1
                if verbose:
                    print(f"{z}   {n} is prime")
            else:
                if not (1 < d < n and n % d == 0):
                    raise ValueError(f"possible way out at {z}")
                outside += 1
                if verbose:
                    print(f"{z}   {n} = {d} × {n // d}")
    if (inside, outside) != (6, 213):
        raise ValueError("unexpected number of sites")
    print("PASS six primes, 213 excluded landings. Neither end of the jump is reachable from zero.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verbose", action="store_true", help="show all 219 norm tests")
    check(parser.parse_args().verbose)
