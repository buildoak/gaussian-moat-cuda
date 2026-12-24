"""Sections 2.1, 2.2 and 2.5. Reproduce the small counts by full-plane searches."""
from collections import Counter
from itertools import product
from math import gcd, isqrt


def norm(p):
    return p[0] ** 2 + p[1] ** 2


def is_prime(n):
    return n >= 2 and all(n % d for d in range(2, isqrt(n) + 1))


def gaussian(p):
    x, y = p
    if x * y:
        return is_prime(norm(p))
    z = abs(x) + abs(y)
    return z % 4 == 3 and is_prime(z)


def neighbours(p, k):
    r = isqrt(k)
    for i, j in product(range(-r, r + 1), repeat=2):
        if 0 < i * i + j * j <= k:
            yield p[0] + i, p[1] + j


def from_seed(k):
    """No outer radius. Follow all allowed jumps from 1+i in the whole plane."""
    queue = [(1, 1)]
    seen = set(queue)
    for p in queue:
        for v in neighbours(p, k):
            if v not in seen and gaussian(v):
                queue.append(v)
                seen.add(v)
    return seen


def sieve(q):
    """Each residue pair in a component must have just one lift from its root."""
    allowed = {p for p in product(range(q), repeat=2) if gcd(norm(p), q) == 1}
    pending = set(allowed)
    frequencies = Counter()
    while pending:
        root = pending.pop()
        lifted = {root: root}
        queue = [root]
        for p in queue:
            for v in neighbours(p, 2):
                residue = (v[0] % q, v[1] % q)
                if residue not in allowed:
                    continue
                if residue in lifted:
                    if lifted[residue] != v:
                        raise ValueError(f"walk between two copies at {lifted[residue]} and {v}")
                else:
                    pending.remove(residue)
                    queue.append(v)
                    lifted[residue] = v
        frequencies[len(lifted)] += 1
    return len(allowed), sum(frequencies.values()), max(frequencies)


def fold(p):
    return tuple(sorted(map(abs, p)))


def check():
    # Check the failure branch too. With the period two sieve, repeated
    # diagonal jumps between sites of odd norm can reach another copy.
    try:
        sieve(2)
    except ValueError as exc:
        if "two copies" not in str(exc):
            raise
    else:
        raise AssertionError("lost the period-two counterexample")
    counts = sieve(390)
    assert counts == (36_864, 7_236, 71)
    print("390-periodic sieve. Surviving sites, components, largest component:", *counts)

    # The split primes 5,13 have Gaussian prime factors of norm 5,13.
    # The ramified factor of 2 has norm 2. The inert prime 3 has norm 9.
    exceptional = {p for p in product(range(-4, 5), repeat=2) if norm(p) in {2, 5, 9, 13}}
    two = from_seed(2)
    assert len(exceptional) == 24 and all(gaussian(p) for p in exceptional)
    assert exceptional <= two and len(two) == 100
    print("K=2. All 24 exceptional primes belong to one closed group of 100.")

    four = from_seed(4)
    octant = {fold(p) for p in four}
    assert len(four) == 720 and len(octant) == 92
    assert {p for p in octant if not p[0] or p[0] == p[1]} == {(0, 3), (0, 7), (0, 11), (1, 1)}
    assert {p for p in octant if norm(p) >= 2053} == {(17, 42)}
    outside = {fold(v) for p in four for v in neighbours(p, 4)} - octant
    assert len(outside) == 363 and not any(gaussian(p) for p in outside)
    print("K=4. 720 primes in the plane, 92 in the octant. All 363 exterior sites fail.")


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Run with assertions enabled.")
    check()
