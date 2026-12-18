"""What can the reader of the two letters in Appendix C.2 see?

Run with Python 3.10 or newer. No files, third-party packages or GPU are needed.
"""
import argparse
from hashlib import sha256

INNER, OUTER = 855000001, 855262145
N = 731188657998898037
K, MARGIN = 40, 6
STEPS = [(u, v) for u in range(-6, 7) for v in range(-6, 7) if 0 < u*u + v*v <= K]
Z = 175926686, 836802521
TWIN = 280907479, 807638314


def check(condition, message):
    if not condition:
        raise ValueError(message)


def strong(n, base):
    d = n - 1
    while d % 2 == 0:
        d //= 2
    x = pow(base, d, n)
    if x == 1:
        return True
    while d < n - 1:
        if x == n - 1:
            return True
        x = x*x % n
        d *= 2
    return False


def small_primes():
    small = []
    for p in range(2, 10001):
        if all(p % q for q in small if q*q <= p):
            small.append(p)
    return small


def dots(corner, side):
    x0, y0 = corner
    lo, hi = -MARGIN, side + MARGIN
    # The extreme sites put the whole halo between the two collars.
    check(0 < x0+lo and x0+hi < y0+lo, 'halo leaves the open octant')
    check((INNER+7)**2 < (x0+lo)**2 + (y0+lo)**2, 'inner collar')
    check((x0+hi)**2 + (y0+hi)**2 < (OUTER-7)**2 < 2**64, 'outer collar')

    small = small_primes()
    primes, errors = set(), set()
    candidates = 0
    for y in range(y0+lo, y0+hi+1):
        for x in range(x0+lo, x0+hi+1):
            n = x*x + y*y
            if any(n % p == 0 for p in small):
                continue
            candidates += 1
            if strong(n, 2):
                # The first twelve prime bases suffice below 2^64 (see README).
                if all(strong(n, a) for a in (3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)):
                    primes.add((x, y))
                else:
                    errors.add((x, y))
    check(candidates <= 16384, 'candidate capacity')
    return primes, errors, candidates


def groups(points):
    # Discover pieces in the order of their first point in the compact bitmap.
    seen, pieces = set(), []
    edges = 0
    for start in sorted(points, key=lambda p: (p[1], p[0])):
        if start in seen:
            continue
        queue = [start]
        seen.add(start)
        for x, y in queue:
            for u, v in STEPS:
                q = x+u, y+v
                if q in points:
                    if u > 0 or (u == 0 and v > 0):
                        edges += 1
                    if q not in seen:
                        seen.add(q)
                        queue.append(q)
        pieces.append(set(queue))
    return pieces, edges


def faces(points, corner, side):
    # On each face, the order is (along the face, signed depth).
    a, b = corner
    for axis, edge in ((1, b), (1, b+side), (0, a), (0, a+side)):
        strip = {p for p in points if abs(p[axis]-edge) <= MARGIN}
        parts, _ = groups(strip)
        key = lambda p: (p[1-axis], p[axis]-edge)
        yield sorted((min(port, key=key) for port in parts), key=key)


def letter(points, corner, side):
    check(0 < len(points) <= 8192, 'unexpected number of points')
    pieces, edges = groups(points)
    ports = list(faces(points, corner, side))
    visible = set().union(*ports)
    saved = [part for part in pieces if not part.isdisjoint(visible)]
    label = {p: i for i, part in enumerate(saved, 1) for p in part}
    counts = [len(face) for face in ports]
    check(len(saved) <= 128 and sum(counts) <= 192, 'report capacity')
    # Both masks, the status byte and all unused positions are zero here.
    labels = [label[p] for face in ports for p in face]
    packet = bytes(counts + labels).ljust(256, b'\0')
    stats = len(points), edges, len(pieces), len(saved)
    return packet, stats, pieces, ports


def experiment(z, side, hex_only):
    x, y = z
    corner = x-x%side, y-y%side
    check(min(x%side, y%side, side-x%side, side-y%side) > MARGIN, 'dot on strip')
    primes, errors, candidates = dots(corner, side)
    check(x*x + y*y == N and errors == {z}, 'unexpected first-round errors')
    a, before, parts, ports = letter(primes, corner, side)
    b, after, merged, new_ports = letter(primes | errors, corner, side)
    check(ports == new_ports, 'port representatives changed')
    joined = next(piece for piece in merged if z in piece)
    sizes = sorted(len(piece) for piece in parts if piece & joined)
    check(len(sizes) == 2 and sum(sizes)+1 == len(joined), 'unexpected merger')
    check((a == b) == (side == 256), 'unexpected byte comparison')
    slots = [p for face in ports for p in face]
    if side == 256:
        check(joined.isdisjoint(slots), 'affected group at a port')
    elif z == Z:
        check((slots[7-4], slots[14-4]) == ((x-1, y+5), (x+5, y-1)), 'P and Q slots')
        check(a[7] != a[14] and b[7] == b[14], 'P to Q connection')
    else:
        check(slots[5-4] == slots[9-4] == (x-2, y-4), 'two slots for one singleton')
        check(a[5] != a[6] and b[5] == b[6], 'singleton connection')
    if hex_only:
        print(a.hex())
        print(b.hex())
        return
    print(f'S={side}  site={z}  corner={corner}  candidates={candidates}')
    for name, stats, packet in [('prime', before, a), ('base2', after, b)]:
        points, edges, pieces, labels = stats
        counts = list(packet[:4])
        print(f'  {name}  {points} dots  {edges} jumps  {pieces} groups  '
              f'{labels} labels  {sum(counts)} ports {counts}')
        print('         SHA-256', sha256(packet).hexdigest())
    changes = [(i, a[i], b[i]) for i in range(256) if a[i] != b[i]]
    print(f'  Joined {sizes} into {len(joined)}. Changed (offset, old, new) {changes}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--hex', action='store_true', help='print only the four S=256 packets')
    args = parser.parse_args()
    for size in ([256] if args.hex else [256, 24]):
        for site in (Z, TWIN):
            experiment(site, size, args.hex)
