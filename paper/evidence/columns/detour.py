"""Erase Z. How far must the impala go? Run with Python 3.10 or newer."""
from collections import deque
from functools import cache
from math import isqrt

from check import HIGH, K, LOW, P, Q, Z, gap, gaussian, need, read, walk

U, V = (497, 60_010_428), (497, 60_010_432)
D = isqrt(K)
SHIFTS = range(-D, D+1)
JUMPS = [(a, b) for a in SHIFTS for b in SHIFTS if 0 < a*a + b*b <= K]
prime = cache(gaussian)


def neighbours(p):
    for a, b in JUMPS:
        q = p[0] + a, p[1] + b
        if q != Z and prime(q):
            yield q


def shortest():
    """Keep every predecessor that is one jump closer to P."""
    need(all(prime(p) for p in (P, Z, Q)), 'expected three primes')
    need(gap(P, Q) > K and max(gap(P, Z), gap(Z, Q)) <= K, 'old distance')
    distance, ways, prev = {P: 0}, {P: 1}, {P: []}
    todo = deque([P])
    while todo:
        p = todo.popleft()
        # There is no restriction on x here. Any walk of at most 49 jumps
        # remains strictly inside this octant since x changes by at most six.
        if distance[p] == 49:
            break
        for q in neighbours(p):
            if q not in distance:
                distance[q] = distance[p] + 1
                ways[q], prev[q] = 0, []
                todo.append(q)
            if distance[q] == distance[p] + 1:
                ways[q] += ways[p]
                prev[q].append(p)
    need(distance.get(Q) == 49 and ways[Q] == 307_200, 'shortest detours')

    # Work back from Q. Keep only sites on a shortest path to Q.
    layers = [{Q}]
    while P not in layers[-1]:
        layers.append({p for q in layers[-1] for p in prev[q]})
    layers.reverse()
    need(sum(map(len, layers)) == 73, 'number of sites')
    need(layers[29:31] == [{U}, {V}], 'steps 29 and 30')
    need(max(x for layer in layers for x, _ in layer) == 497, 'maximum x')
    path = [Q]
    while path[-1] != P:
        path.append(min(prev[path[-1]]))
    return path[::-1], layers


def cut():
    """Construct and check two lines over 0 ≤ x ≤ 497, leaving Z and V aside."""
    xs = range(498)

    def rises(x):
        for dx in SHIFTS:
            if x+dx in xs:
                yield x+dx, isqrt(K-dx*dx)

    def band():
        for x in xs:
            for y in range(a[x]+1, b[x]+1):
                yield x, y

    a = [60_010_407] * len(xs)
    while True:
        b = [max(a[u]+h for u, h in rises(x)) for x in xs]
        need(max(b) <= 60_010_470, 'upper line too high')
        add = [p for p in band() if p not in (Z, V) and prime(p)]
        if not add:
            break
        for x, y in add:
            a[x] = max(a[x], y)
    a = [min(b[u]-h for u, h in rises(x)) for x in xs]

    # Check the finished drawing directly. Every start is green and every
    # finish is above the colours. The first jump out of green must be U → V.
    need((min(a)+1)**2 > LOW**2 + K + isqrt(4*K*LOW**2), 'inner collar')
    need(max(b)**2 + 497**2 < HIGH**2 + K - isqrt(4*K*HIGH**2), 'outer collar')
    need(all(a[x]+h <= b[u] for x in xs for u, h in rises(x)), 'escaped the belt')
    need(sum(b)-sum(a) == 4478, 'size of belt')
    need({p for p in band() if prime(p)} == {Z, V}, 'primes in the belt')
    need({(x, y) for x, y in neighbours(V) if x in xs and y <= a[x]} == {U}, 'jump to V')
    need(P[1] <= a[P[0]] and Q[1] > b[Q[0]], 'positions of P and Q')


def crossing(path):
    """Splice the detour into the old crossing, dropping the doubled-back ends."""
    doc = read('narrow.json')
    old = walk(doc, 450)
    z = old.index(Z)
    before, after = set(old[:z]), set(old[z+1:])
    i = max(i for i, p in enumerate(path) if p in before)
    j = min(j for j, p in enumerate(path) if p in after)
    need(i < j, 'overlap')
    points = old[:old.index(path[i])] + path[i:j+1] + old[old.index(path[j])+1:]
    doc['source'] = 'first two columns, x <= 497'
    doc['path'] = [{'a': x, 'b': y} for x, y in points]
    need(Z not in walk(doc, 497), 'Z is still on the walk')
    need(len(points) == 8446, 'crossing length')
    return points


if __name__ == '__main__':
    path, layers = shortest()
    print('P to Q without Z. 307,200 shortest paths of 49 jumps on 73 distinct primes.')
    cut()
    print(f'Every crossing without Z at x ≤ 497 uses {U} to {V}.')
    points = crossing(path)
    print(f'One such crossing takes {len(points)-1:,} jumps.')
