"""Find a drawing and a walk. Run quick.py to check them independently.

By default compare both files byte for byte. With --out DIR, write the
proposals to a new directory. Neither mode changes the recorded files.
"""

import argparse
from hashlib import sha256
import json
from math import isqrt
from pathlib import Path
import sys

from quick import CURVES, HERE, RADII, require

DISC = [(i, isqrt(36-i*i)) for i in range(-6, 7)]
SQUARE = [(-1, 1), (0, 1), (1, 1)]


def spans(bits):
    """Runs of set bits, represented by inclusive intervals."""
    while bits:
        lo = (bits & -bits).bit_length() - 1
        rest = bits >> lo
        # Adding one flips the whole low run and the first zero after it.
        length = (rest ^ (rest+1)).bit_length() - 1
        yield lo, lo+length-1
        bits = bits >> (lo+length) << (lo+length)


def band(lo, hi):
    return (1 << (hi+1)) - (1 << lo)


def union(a, b):
    return {x: a.get(x, 0) | b.get(x, 0) for x in a.keys() | b.keys()}


def sweep(region, *, inside=False, steps=DISC):
    """In either direction use the same stencil, including its centre.
    Normally keep the sites with at least one possible landing in the region.
    With inside=True insist that every possible landing be in it.
    """
    out = {}
    for x, row in region.items():
        valid = row
        for dx, h in steps:
            v = region.get(x+dx, 0) if inside else row
            mask = v
            for dy in range(1, h+1):
                if inside:
                    mask &= (v << dy) & (v >> dy)
                else:
                    mask |= (v << dy) | (v >> dy)
            if inside:
                valid &= mask
            else:
                out[x+dx] = out.get(x+dx, 0) | mask
        if inside and valid:
            out[x] = valid
    return out


def smooth(region):
    """Close with a square of side 65. Fill bounded four-neighbour holes."""
    for inward in (False, True):
        for _ in range(32):
            region = sweep(region, inside=inward, steps=SQUARE)

    # Partition the blank paper into vertical runs. Start at the edge of
    # the sheet. Two runs in adjacent columns meet if their bits intersect.
    top = max(w.bit_length() for w in region.values())
    left, right = min(region), max(region)
    holes, queue = {}, []
    for x in range(left, right+1):
        holes[x] = set()
        for lo, hi in spans(band(0, top) ^ region.get(x, 0)):
            if lo == 0 or hi == top or x in (left, right):
                queue.append((x, band(lo, hi)))
            else:
                holes[x].add(band(lo, hi))
    for x, row in queue:
        for t in (x-1, x+1):
            for run in list(holes.get(t, ())):
                if run & row:
                    holes[t].remove(run)
                    queue.append((t, run))
    return union(region, {x: sum(runs) for x, runs in holes.items() if runs})


def clip(candidate, base, below):
    """Smoothing may have put new primes on the boundary. Remove them
    and every prime accessible from them before taking the interior.
    """
    seen, queue = {}, []

    def try_site(x, y):
        bit = 1 << y
        if candidate.get(x, 0) & bit and not seen.get(x, 0) & bit:
            seen[x] = seen.get(x, 0) | bit
            if below.prime(x*x + (y+base)**2):
                candidate[x] ^= bit
                queue.append((x, y))

    interior = sweep(candidate, inside=True)
    for x, row in candidate.items():
        for lo, hi in spans(row ^ interior.get(x, 0)):
            for y in range(lo, hi+1):
                try_site(x, y)
    for x, y in queue:
        for dx, dy in below.MOVES:
            try_site(x+dx, y+dy)
    return sweep(candidate, inside=True)


def drawing(seeds, cloud, below):
    """Start with a six-unit margin around every prime in the search.
    Two windows. We smooth only the western one.
    """
    rows = []
    for west in (True, False):
        def here(x):
            return (x < 39_420_000) == west

        # One integer per column. Leave room below for all the shifts.
        base = min(y for x, y in seeds | cloud if here(x)) - 50

        def pack(points):
            data = {}
            for x, y in points:
                if here(x):
                    data[x] = data.get(x, 0) | (1 << (y-base))
            return data

        def unpack(bits):
            return [[lo+base, hi+base] for lo, hi in spans(bits)]

        s = pack(seeds)
        region = union(sweep(pack(cloud)), s)
        a = clip(smooth(region), base, below) if west else sweep(region, inside=True)
        b = union(sweep(a), s)
        for x in sorted(b):
            rows.append([x, unpack(a.get(x, 0)), unpack(b[x])])
    return rows


def walk(starts, destination, cloud, below, inner=0):
    """Search backwards, one distance at a time. For ties between starts
    take the smallest norm. For ties on a step use the first neighbour
    found in the fixed order of displacements.
    """
    def available(p):
        return inner**2 <= below.norm(p) <= 66_297_531**2

    allowed = {p for p in starts if available(p)
               and (inner == 0 or below.norm(p) <= (inner+6)**2)}
    moves = [(dx, dy) for dx, dy in below.MOVES if (dx+dy) % 2 == 0]
    step = {destination: None}
    front = [destination]
    while front:
        found = allowed.intersection(front)
        if found:
            path = [min(found, key=lambda p: (below.norm(p), p))]
            while path[-1] != destination:
                path.append(step[path[-1]])
            return path
        following = []
        for x, y in front:
            for dx, dy in moves:
                p = x+dx, y+dy
                if p in cloud and p not in step and available(p):
                    step[p] = (x, y)
                    following.append(p)
        front = following
    raise ValueError("no route to the given destination")


def proposals(below):
    intervals = (CURVES / "below.txt").read_bytes()
    require(sha256(intervals).hexdigest() == below.DIGEST, "changed input")
    seeds = below.cells(intervals) - {below.FIRST, below.SECOND}
    starts = {p for p in seeds if below.prime(below.norm(p))}
    reached, _ = below.components(starts)
    cloud = set(reached)
    require(len(starts) == 1_028 and len(cloud) == 87_058, "different search")
    rows = drawing(seeds, cloud, below)

    # Start anywhere on the list, then start on the narrow strip instead.
    # The extra jump in the latter walk goes right to the former start.
    peak = max(cloud, key=below.norm)
    middle = walk(starts, peak, cloud, below)
    common = walk(starts, peak, cloud, below, RADII[0])
    require(len(middle) == 1_310 and common[1:] == middle, "different last 1,309 jumps")

    # Head out from the second prime on the list to the common launch point.
    runner = sorted(starts, key=below.norm)[1]
    approach = walk({common[0]}, runner, cloud, below)[::-1]
    require(len(approach) == 117, "different first 116 jumps")
    path = approach + middle
    return {
        "shape.json": (json.dumps(rows, separators=(",", ":")) + "\n").encode("ascii"),
        "road.csv": ("x,y\n" + "".join(f"{x},{y}\n" for x, y in path)).encode("ascii"),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, help="create a fresh directory for the two files")
    out = parser.parse_args().out
    if out is not None and out.exists():
        parser.error("--out must name a new directory")

    # Keep the older search and its local imports confined to this script.
    sys.path.insert(0, str(CURVES))
    import below
    files = proposals(below)
    if out is not None:
        out.mkdir()
    for name, data in files.items():
        if out is None:
            require((HERE / name).read_bytes() == data, f"changed {name}")
            print(f"Matched {name}  {len(data):,} bytes")
        else:
            with (out / name).open("xb") as f:
                f.write(data)
            print(f"Wrote {out / name}")


if __name__ == "__main__":
    main()
