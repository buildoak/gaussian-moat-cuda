# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Would sending each label just once on a face save six entries?

Rebuild the two clipped halos, their common strip and the union by direct
breadth-first searches. Match the two face lists against each CPU, debug and
production capture. This tests a proposed change to one interface only.
"""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import argparse
import gzip
import json

X, Y = 19_999_744, 70_206_976
LO, HI = 73_000_000**2, 73_008_192**2
STEPS = [(i, j) for i in range(-6, 7) for j in range(-6, 7) if 0 < i*i + j*j <= 36]
BASES = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def prime(n):
    # All coordinates in these halos are off-axis. These norms are between
    # 37 and 2^54 (Sorenson and Webster, Theorem 1.1).
    check(37 < n < 2**54, "norm out of range")
    if any(n % p == 0 for p in BASES):
        return False
    d = n - 1
    s = 0
    while not d % 2:
        s += 1
        d //= 2
    for a in BASES:
        b = pow(a, d, n)
        if b in (1, n-1):
            continue
        for _ in range(s-1):
            b = b*b % n
            if b == n-1:
                break
        else:
            return False
    return True


def halo(y0):
    return {(x, y) for y in range(y0-6, y0+263) for x in range(X-6, X+263)
            if 0 < x <= y and LO <= x*x+y*y <= HI and prime(x*x+y*y)}


def search(points, start):
    prev = {start: None}
    queue = [start]
    for x, y in queue:
        for i, j in STEPS:
            q = (x+i, y+j)
            if q in points and q not in prev:
                queue.append(q)
                prev[q] = (x, y)
    return prev


def labels(points, key, keep=lambda p: True):
    # First retained component encountered gets label 1.
    lab = {}
    used = 0
    for p in sorted(points, key=key):
        if p in lab:
            continue
        group = search(points, p)
        visible = any(map(keep, group))
        used += visible
        lab.update(dict.fromkeys(group, used if visible else 0))
    return lab


def in_report(p, y0):
    x, y = p
    return (min(x-X, y-y0, X+256-x, y0+256-y) <= 6
            or x*x+y*y <= 73_000_006**2 or x*x+y*y >= 73_008_186**2)


def check_capture(path, rows):
    raw = gzip.decompress(path.read_bytes())
    check(sha256(raw).hexdigest() == path.name.split(".")[0], "changed capture")
    capture = json.loads(raw)
    for name, face, y0, points, expected in rows:
        tile, = [tile for tile in capture["tiles"] if tile["name"] == name]
        for field in ("origin", "radii", "prime_pos", "cpu_report", "debug_report", "dispatch_report"):
            check(type(tile[field]) is list and all(type(x) is int for x in tile[field]), f"{field} type")
        check(tile["origin"] == [X, y0] and tile["radii"] == [73000000, 73008192], "geometry")
        pos = sorted((y-y0+6)*269 + x-X+6 for x, y in points)
        check(tile["prime_pos"] == pos, "prime coordinates")
        for field in ("cpu_report", "debug_report", "dispatch_report"):
            packet = tile[field]
            check(len(packet) == 256 and all(0 <= x <= 255 for x in packet), "packet")
            check(sum(packet[:4]) <= 192 and packet[228] == 0, "status")
            offset = 4 + sum(packet[:face])
            check(packet[offset:offset+packet[face]] == expected, f"{name} {field} entries")
    return capture["tiles"][0]["device"]


def stitched(up, down):
    """Represent each local group once. A pair of matching positions identifies two groups."""
    tag = {(t, g): (t, g) for t, row in enumerate((up, down)) for g in row}
    for x, y in zip(up, down, strict=True):
        a, b = tag[0, x], tag[1, y]
        for k in tag:
            if tag[k] == b:
                tag[k] = a
    return tag


def main(folder):
    a, b = halo(Y), halo(Y-256)
    common = a & b
    # The canonical key for a horizontal port is (x,y). The compact
    # prime indices order the same points by (y,x), separately per tile.
    port = labels(common, key=lambda p: p)
    reps = [min(p for p in port if port[p] == j) for j in range(1, max(port.values())+1)]
    la = labels(a, lambda p: p[::-1], lambda p: in_report(p, Y))
    lb = labels(b, lambda p: p[::-1], lambda p: in_report(p, Y-256))
    ab = labels(a | b, lambda p: p)
    check((len(a), len(b), len(a|b), len(common), len(reps)) == (2506, 1052, 3440, 118, 22), "geometry counts")
    top, low = [la[p] for p in reps], [lb[p] for p in reps]
    rows = (("T", 0, Y, a, top), ("bottom", 1, Y-256, b, low))
    devices = Counter(check_capture(f, rows) for f in sorted(folder.glob("*.capture.gz")))
    check("NVIDIA GeForce RTX 4090" in devices and any("A100" in d for d in devices), "missing capture")
    print("Checked", dict(devices))
    print("Above", top)
    print("Below", low)
    up, down = list(dict.fromkeys(top)), list(dict.fromkeys(low))
    check((len(up), len(down), len({ab[p] for p in reps})) == (16, 16, 10), "group counts")
    joined = stitched(top, low)
    lost = stitched(up, down)
    # Compare all 118*118 pairs of shared primes to the direct search.
    # Their true components do not depend on any naming convention.
    for p in common:
        for q in common:
            check((joined[0, la[p]] == joined[1, lb[q]]) == (ab[p] == ab[q]), "ordinary merge")
    check(len(set(joined.values())) == 10 and len(set(lost.values())) == 16, "merges")
    check((up[4], down[4]) == (2, 22), "false fifth match")
    check(lost[0, 2] == lost[1, 22] and lost[0, 2] != lost[0, 13], "wrong partition")
    print("The 22 positions recover all 118 x 118 answers, in ten classes.")
    print("Keep only first occurrences. Both send 16 entries. Entry five joins 2 to 22.")
    p, q, r = reps[2], reps[4], reps[5]  # ports 3, 5 and 6
    check((la[p], la[r], lb[q], lb[p], lb[r]) == (13, 2, 22, 9, 9), "naming")
    check(ab[p] == ab[r] != ab[q], "direct connectivity")
    sizes = Counter(ab.values())
    check((sizes[ab[r]], sizes[ab[q]]) == (63, 21), "sizes")
    print("Those two groups belong to separate components of 63 and 21 primes in the two halos.")
    prev = search(b, p)
    path = []
    while r is not None:
        path.append(r)
        r = prev[r]
    check(len(path) == 9 and path[-1] == p, "lost route")
    print("A route from group 13 to group 2 through group 9 takes eight jumps.")
    print(*reversed(path), sep="\n")

    # Local offsets for the illustrated example. The class sizes and the
    # statement of disconnection above come from the two *whole* halos.
    def offset(point):
        return point[0] - X, point[1] - Y

    crop = {offset(v): ab[v] for v in a | b if
            17 <= v[0] - X <= 49 and -15 <= v[1] - Y <= 10}
    return dict(top=top, low=low, points=crop, route=list(map(offset, reversed(path))),
                ports=list(map(offset, reps)), sizes=[sizes[ab[v]] for v in reps])



if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, nargs="?", default=Path(__file__).resolve().parent / "measurements")
    main(parser.parse_args().folder)
