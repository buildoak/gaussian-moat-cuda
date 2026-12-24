# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Erase one prime from the drawing. Then erase its entire component."""
from argparse import ArgumentParser
from collections import deque
from hashlib import sha256
import json
from math import isqrt
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from outline import CUT, Point, contains, decode
from verify import build, inventory, require

A = (0, 66899419)
B = (0, 66899423)
SEED = (40589, 66869520)
AREA = 5391421281
MOVES = [(a, b) for a in range(-6, 7) for b in range(-6, 7) if 0 < a*a+b*b <= 36]


def keep(x: int, y: int) -> bool:
    if x == 0:
        return y % 4 == 3 and all(y % p for p in range(3, isqrt(y) + 1, 2))
    n = x*x + y*y
    return n % 2 == 1 and pow(2, n-1, n) == 1


def tiny() -> set[Point]:
    # Enumerate in the plane. First retain a superset of the primes by
    # Fermat. Check the few survivors with twelve bases afterwards.
    pending = deque([A])
    found = {A}
    checked = {A}
    while pending:
        u, v = pending.popleft()
        for a, b in MOVES:
            z = u+a, v+b
            if z in checked:
                continue
            checked.add(z)
            if keep(*z):
                found.add(z)
                require(len(found) <= 11, "unexpected neighbour")
                pending.append(z)
    require(len(found) == 11 and B in found and len(checked) == 415, "wrong local set")
    for x, y in found:
        n = x*x+y*y
        if x == 0:
            require(keep(x, y), "bad axis prime")
            continue
        d = n-1
        while d % 2 == 0:
            d //= 2
        for a in (2,3,5,7,11,13,17,19,23,29,31,37):
            e = d
            while e < n-1 and pow(a, e, n) != n-1:
                e *= 2
            require(e < n-1 or pow(a, d, n) == 1, "bad off-axis prime")
    return found


def change(data: bytes, sites: set[Point]) -> bytes:
    # Out and back along any connector gives an even number of toggles.
    head, bits = data.split(b'\n', 1)
    x, y, count = map(int, head.split()[1:])
    low = min(b for _, b in sites)
    require(count % 4 == 0 and low < y, "wrong original walk")
    path = [2]*x + [3]*(y-low)
    steps = path.copy()
    for a, b in sorted(sites):
        steps.extend([0]*a + [1]*(b-low) + [0,1,2,3] + [3]*(b-low) + [2]*a)
    steps.extend(k ^ 2 for k in reversed(path))
    extra = bytearray((len(steps)+3)//4)
    for i, d in enumerate(steps):
        extra[i//4] |= d << (2*(i % 4))
    return f"gaussian-cut-v1 {x} {y} {count+len(steps)}\n".encode() + bits + extra


def run(out: Path, lean: Path | None):
    inventory()
    points = tiny()
    octant = {(abs(x), y) for x, y in points}
    require(len(octant) == 7 and SEED not in points, "folding failure")
    paths = [(x, y) for x, y in points if 0 < x*x + (y-A[1])**2 <= 36]
    require(len(paths) == 5, "wrong number of ways into the hole")
    print("All eleven primes", sorted(points), flush=True)
    print("Neighbours of the erased prime", sorted(paths), flush=True)
    data = CUT.read_bytes()
    original = decode()
    require(all(contains(original, p) for p in octant | {SEED}), "missing prime")
    checker = build(out, "check_cut")
    for name, erased in [("one", {A}), ("seven", octant)]:
        file = out / (name + ".cut")
        file.write_bytes(change(data, erased))
        print(name, sha256(file.read_bytes()).hexdigest(), flush=True)
        new = decode(file)
        require(original.keys() == new.keys(), "unexpected changed columns")
        # An isolated site toggles endpoints y and y+1. Check *all* columns.
        diff = {(x, y) for x in original if original[x] != new[x]
                for y in set(original[x]) ^ set(new[x])}
        require(diff == {(x, y+i) for x, y in erased for i in (0, 1)}, "other changes")
        require(contains(new, SEED) and all(not contains(new, p) for p in erased),
                "wrong colours")
        proc = subprocess.run([checker, file], capture_output=True, text=True)
        if name == "one":
            require(proc.returncode == 2 and "retained pair across cut" in proc.stderr
                    and "(0,66899419)" in proc.stderr, "failed to find the hole")
            print(proc.stderr.splitlines()[0], flush=True)
        else:
            proc.check_returncode()
            result = json.loads(proc.stdout)
            require(result["result"] == "SEPARATED" and result["area"] == AREA-7
                    and result["seed"] == list(SEED), "unexpected second result")
            print("Separated again", result["area"], "sites", flush=True)
        if lean:
            status = 1 if name == "one" else 0
            require(subprocess.run([lean, file]).returncode == status, "Lean check failed")


if __name__ == "__main__":
    cli = ArgumentParser(description=__doc__)
    cli.add_argument("--save", type=Path, help="fresh directory for the checker and both drawings")
    cli.add_argument("--lean", type=Path, help="also try the historical compiled Lean island checker")
    args = cli.parse_args()
    if args.save:
        args.save.mkdir()
        run(args.save.resolve(), args.lean)
    else:
        with TemporaryDirectory() as path:
            run(Path(path), args.lean)
