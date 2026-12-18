"""Check the two walks and the obstruction in Appendix C.5. Python 3.10 or newer."""
import json
from math import isqrt
from pathlib import Path

HERE = Path(__file__).resolve().parent
LOW, HIGH, K = 60_000_000, 60_032_768, 40
P, Z, Q = (449, 60_010_446), (450, 60_010_451), (449, 60_010_454)
BASES = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)


def need(condition, message):
    if not condition:
        raise ValueError(message)


def unique(fields):
    obj = dict(fields)
    need(len(obj) == len(fields), 'duplicate field')
    return obj


def read(name):
    return json.loads((HERE / name).read_text(encoding='ascii'), object_pairs_hook=unique)


def table(name):
    return [list(map(int, line.split())) for line in
            (HERE / name).read_text(encoding='ascii').splitlines()]


def norm(p):
    x, y = p
    return x*x + y*y


def gap(p, q):
    return norm((p[0] - q[0], p[1] - q[1]))


def prime(n):
    """Sorenson and Webster, Theorem 1.1. The first twelve prime bases suffice here."""
    need(37 < n < 2**64, 'primality domain')
    if n % 2 == 0:
        return False
    d = n - 1
    while d % 2 == 0:
        d //= 2
    for a in BASES:
        z = pow(a, d, n)
        if z == 1:
            continue
        m = d
        while m < n-1 and z != n-1:
            z = z*z % n
            m *= 2
        if m == n-1:
            return False
    return True


def gaussian(p):
    x, y = p
    if x == 0:
        return y % 4 == 3 and prime(y)
    return prime(norm(p))


def walk(doc, limit):
    need(type(doc) is dict and set(doc) == {
        'schema_version', 'k_sq', 'region', 'r_inner', 'r_outer', 'source', 'path'
    }, 'fields')
    for key, value in [('schema_version', 1), ('k_sq', K), ('r_inner', LOW), ('r_outer', HIGH)]:
        need(type(doc[key]) is int and doc[key] == value, key)
    need(doc['region'] == 'full-octant', 'octant')
    need(doc['source'] == f'first two columns, x <= {limit}', 'source')
    need(type(doc['path']) is list and len(doc['path']) > 1, 'path')
    points = []
    for row in doc['path']:
        need(type(row) is dict and set(row) == {'a', 'b'}, 'point fields')
        x, y = row['a'], row['b']
        need(type(x) is int and type(y) is int, 'integer coordinates')
        need(0 <= x <= limit and x <= y, 'outside the strip')
        p = x, y
        n = norm(p)
        need(LOW**2 <= n <= HIGH**2, 'outside the ring')
        if points:
            need(0 < gap(p, points[-1]) <= K, f'jump to {p}')
        need(gaussian(p), f'composite at {p}')
        points.append(p)
    need(len(set(points)) == len(points), 'repeated point')
    need(norm(points[0]) <= LOW**2 + K + isqrt(4*K*LOW**2), 'inner collar')
    need(norm(points[-1]) >= HIGH**2 + K - isqrt(4*K*HIGH**2), 'outer collar')
    return points


def blank(p, divisor):
    x, y = p
    if x == 0 and y % 4 != 3:
        need(divisor == 0, 'axis marker')
        return
    candidate = norm(p) if x else y
    need(1 < divisor < candidate and candidate % divisor == 0, f'divisor for {p}')


def boundary(shape, divisors, neighbours):
    need(type(shape) is dict and set(shape) == {'A', 'B'}, 'two lines')
    a, b = shape['A'], shape['B']
    for top in [a, b]:
        need(type(top) is list and len(top) == 451, 'one height per column')
        need(all(type(y) is int and LOW < y < HIGH for y in top), 'height')
    need(len(divisors) == 451 and len(neighbours) == 7, 'certificate length')
    # These two tests put every possible start in A and every finish above B.
    need((min(a)+1)**2 > LOW**2 + K + isqrt(4*K*LOW**2), 'start')
    need(max(b)**2 + 450**2 < HIGH**2 + K - isqrt(4*K*HIGH**2), 'finish')
    for x in range(451):
        for u in range(max(0, x-6), min(450, x+6) + 1):
            need(a[x] + isqrt(K - (x-u)**2) <= b[u], f'escape from column {x} to {u}')
        row = divisors[x]
        sites = [(x, y) for y in range(a[x]+1, b[x]+1) if (x, y) != Z]
        need(len(row) == len(sites)+1 and row[0] == x, 'wrong divisor row')
        for p, d in zip(sites, row[1:], strict=True):
            blank(p, d)
    need(sum(b)-sum(a) == 4112, 'size of belt')
    need(P[1] <= a[P[0]] and a[Z[0]] < Z[1] <= b[Z[0]] and b[Q[0]] < Q[1], 'three places')
    need(all(gaussian(p) for p in (P, Z, Q)), 'expected three primes')
    need(gap(P, Z) == 26 and gap(Z, Q) == 10 and gap(P, Q) == 64, 'geometry')
    for x, row in enumerate(neighbours, start=444):
        need(len(row) == 14 and row[0] == x, 'wrong disk row')
        for y, d in enumerate(row[1:], start=Z[1]-6):
            p = x, y
            if gap(p, Z) > K or p in (P, Z, Q):
                need(d == 0, 'skip marker')
            else:
                blank(p, d)


def columns():
    # Out to x = 518 the ring occupies the same integer heights at every x,
    # with the one extra point (0, HIGH). Tile sides are closed.
    need((LOW-1)**2 + 518**2 < LOW**2 and (HIGH-1)**2 + 518**2 < HIGH**2, 'horizontal extent')
    side = 256
    start = (LOW-1) // side
    sizes = [last // side + 1 - start for last in (HIGH, HIGH-1)]
    need(sizes == [130, 129], 'column heights')
    need(2*side + isqrt(K) == 518, 'halo')
    print('130 tiles plus 129 tiles. The additional lattice point is on the axis.')


def main():
    columns()
    boundary(read('boundary.json'), table('divisors.txt'), table('neighborhood.txt'))
    print('The 4,112 sites include one prime, Z. Only P and Q can jump to Z in the strip.')
    thin = walk(read('narrow.json'), 450)
    wide = walk(read('two.json'), 518)
    need(thin[2686:2689] == [P, Z, Q], 'the forced jumps')
    need((thin[0], thin[-1]) == (wide[0], wide[-1]), 'endpoints')
    need((len(thin), len(wide)) == (8427, 8416), 'walk lengths')
    for path in [thin, wide]:
        peak = max(x for x, _ in path)
        print(f'{len(path)-1:,} jumps, {path[0]} to {path[-1]}, largest x = {peak}.')


if __name__ == '__main__':
    main()
