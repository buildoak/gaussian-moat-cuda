"""How soon can I pick up my old walk again? Python 3.10+, no other inputs."""
from collections import Counter
from functools import lru_cache
from math import gcd, prod

# We can go anywhere on the Gaussian plane. Subtract 60,010,000 from heights.
A, B = (444, 405), (442, 533)
P, Z, Q = (449, 446), (450, 451), (449, 454)
U, V = (497, 428), (497, 432)
D = (455, 478)


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def norm(p):
    x, y = p
    return x*x + (y + 60_010_000)**2


def screen(n):
    # Fermat can rule a candidate out. A survivor may be composite.
    return n == 2 or (n > 2 and n % 2 == 1 and pow(2, n-1, n) == 1)


def factors(n):
    """Propose factors, with a shortcut for an apparently prime remainder.

    Using only base two here proposes 341 for 4,093 and 561 for 1,123.
    Both would fail the subsequent recursive proof.
    """
    d = 2
    while d*d <= n:
        if n % d == 0:
            while n % d == 0:
                yield d
                n //= d
            if screen(n) and all(a >= n or pow(a, n-1, n) == 1 for a in (3, 5, 7, 11)):
                break
        d = d + 1 if d == 2 else d + 2
    if n > 1:
        yield n


@lru_cache(None)
def prove_prime(n):
    """Verify a Lucas proof, including the proposed factors of n-1.

    For each prime power dividing n-1 the order of some unit contains
    that entire power. The group of units then has at least n-1 members.
    """
    if n == 2:
        return
    require(screen(n), 'composite proposed as prime')
    qs = list(factors(n-1))
    require(prod(qs) == n-1 and all(2 <= q < n for q in qs), 'incomplete factors')
    for q in set(qs):
        prove_prime(q)
        require(any(pow(a, n-1, n) == 1 and pow(a, (n-1)//q, n) != 1
                    for a in range(2, min(n, 1000))), f'no witness for {n}, factor {q}')


steps = [(i, j) for i in range(-6, 7) for j in range(-6, 7) if 0 < i*i+j*j <= 40]


@lru_cache(None)
def proposed(p):
    x, y = p
    require(x > 0 and y+60_010_000 > 0, 'need the separate axis rule')
    return screen(norm(p))


def roads(start, finish, erase):
    """All shortest walks, allowing even composites that pass the screen."""
    seen = {start, Z} if erase else {start}
    wave = {start}
    parents = {start: set()}
    while finish not in wave:
        next_wave = set()
        for x, y in wave:
            for dx, dy in steps:
                q = x + dx, y + dy
                if q not in seen and proposed(q):
                    next_wave.add(q)
                    parents.setdefault(q, set()).add((x, y))
        require(next_wave, 'no road')
        seen.update(next_wave)
        wave = next_wave
    # Keep only sites on a shortest walk to the specified finish.
    waves = [{finish}]
    while start not in waves[-1]:
        waves.append(set().union(*(parents[p] for p in waves[-1])))
    # Every true walk was allowed. Now check that every shortest walk
    # in this larger graph is itself genuine.
    for row in waves:
        for p in row:
            prove_prime(norm(p))
    return waves[::-1], parents


def tally(levels, parents):
    forward = Counter({next(iter(levels[0])): 1})
    for layer in levels[1:]:
        for z in layer:
            forward[z] = sum(forward[p] for p in parents[z])
    backward = Counter({next(iter(levels[-1])): 1})
    for layer in reversed(levels[1:]):
        for z in layer:
            for p in parents[z]:
                backward[p] += backward[z]
    n = forward[next(iter(levels[-1]))]
    for layer in levels:
        require(sum(forward[z]*backward[z] for z in layer) == n, 'walk count')
    return forward, backward


def earliest(before, after, parents):
    # For each old prefix remember the first point where a repaired route
    # could rejoin. Stamp it just once, even if several later meetings work.
    extra = len(after)-len(before)
    batches = {A: Counter({None: 1})}
    for j in range(1, len(before)):
        for z in before[j]:
            groups = Counter()
            for p in parents[z]:
                groups.update(batches[p])
            if z in after[j+extra] and None in groups:
                groups[j] = groups.pop(None)
            batches[z] = groups
    return dict(sorted(batches[B].items()))


def main():
    old, left = roads(A, B, False)
    new, right = roads(A, B, True)
    for levels, edges, length, count, ndots in (
            (old, left, 34, 77_568, 73), (new, right, 42, 3_200, 58)):
        f, b = tally(levels, edges)
        require(len(levels)-1 == length and f[B] == count and sum(map(len, levels)) == ndots,
                'changes to walks, sites or distances')
        require(min(x for row in levels for x, y in row) >= 0
                and max(x for row in levels for x, y in row) <= 518, 'left the corridor')
        print(len(levels)-1, 'jumps,', f[B], 'walks,', sum(map(len, levels)), 'primes')
        for label, p in zip('PZQUVD', (P, Z, Q, U, V, D)):
            print('  At', label, f[p], 'ways in and', b[p], 'ways out')
    require(old[15] == {Z} and old[16] == {Q}, 'expected Z, Q')
    require(new[16] == {U} and new[17] == {V}, 'expected U, V')
    require(new[30] == {D}, 'D must be mandatory after erasure')
    shared = set.union(*old) & set.union(*new)
    require(len(shared) == 16, 'shared prime count')
    print('Both drawings together contain', len(set.union(*new, *old)), 'different primes.')
    print('Shared primes including both ends', len(shared))
    distribution = earliest(old, new, left)
    require(distribution == {22: 768, 23: 3072, 33: 36864, 34: 36864}, 'first meetings')
    require(old[22] & new[30] == {D}, 'earliest possible meeting')
    unit = gcd(*distribution.values())
    print('Old jumps | New jumps | Old walks | Out of', sum(distribution.values())//unit)
    for j, n in distribution.items():
        print(f'{j:9} | {j+len(new)-len(old):9} | {n:9} | {n//unit:9}')


if __name__ == '__main__':
    main()
