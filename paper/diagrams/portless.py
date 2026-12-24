# /// script
# requires-python = ">=3.8"
# dependencies = []
# ///
"""Check the four primes after Lemma 8 in §4.5. Run python3 -B portless.py.

Enumerate the entire closed octant of each annulus. Determine connectivity
before looking at the grid, so the test does not assume the width condition.
"""

from math import isqrt


INNER, SIDE, JUMP = 131, 16, 2
CHAIN = {(5, 132), (5, 134), (5, 136), (5, 138)}


def norm(p):
    a, b = p
    return a*a + b*b


def prime(n):
    return n > 1 and all(n % d for d in range(2, isqrt(n) + 1))


def primes(outer):
    for b in range(outer + 1):
        for a in range(b + 1):
            n = norm((a, b))
            if INNER**2 <= n <= outer**2:
                if (a == 0 and b % 4 == 3 and prime(b)) or (a > 0 and prime(n)):
                    yield a, b


def components(points):
    unseen = set(points)
    while unseen:
        first = unseen.pop()
        group, stack = {first}, [first]
        while stack:
            a, b = stack.pop()
            near = {(x, y) for x, y in unseen if (x-a)**2 + (y-b)**2 <= JUMP**2}
            unseen -= near
            group.update(near)
            stack.extend(near)
        yield group


def check(outer, counts, wide):
    points = set(primes(outer))
    groups = list(components(points))
    inner = {p for p in points if norm(p) <= (INNER + JUMP)**2}
    finish = {p for p in points if norm(p) >= (outer - JUMP)**2}
    reached = [g for g in groups if g & inner]
    crossings = [g for g in reached if g & finish]
    assert (len(points), len(groups)) == counts
    assert CHAIN in reached and CHAIN & inner == {(5, 132)}
    assert CHAIN & finish == (set() if wide else {(5, 138)})
    assert crossings == ([] if wide else [CHAIN])

    # For K = 4 both the jump limit and the halo margin are exactly two.
    gap = outer - INNER - 2*JUMP
    assert 2*JUMP < SIDE and gap > 0
    assert (gap**2 > 2*SIDE**2) == wide
    # Signed distances to all four faces of tile (0, 8).
    distances = [min(a, SIDE-a, b-8*SIDE, 9*SIDE-b) for a, b in CHAIN]
    assert min(distances) == 4 > JUMP
    census = sum(map(len, reached))
    without_chain = sum(len(g) for g in reached if g != CHAIN)
    assert (census, without_chain) == (49, 45)

    print(f"Radii {INNER} to {outer}. Width condition satisfied: {wide}")
    print(f"  {len(points)} primes, {len(groups)} components, {len(crossings)} crossing.")
    print(f"  {sorted(CHAIN)} has no port. Marks: {'I' if wide else 'I and O'}.")
    print(f"  Reachable from the inner collar: {census}. Omitting these four: {without_chain}.")


if __name__ == '__main__':
    if not __debug__:
        raise RuntimeError("Run with assertions enabled.")
    check(140, (129, 46), wide=False)
    check(160, (429, 138), wide=True)
