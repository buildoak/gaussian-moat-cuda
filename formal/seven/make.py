# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Start with the target point. Rediscover the walk and both certificate inputs."""
from __future__ import annotations
import argparse
from collections import defaultdict, deque
from hashlib import sha256
import json
import lzma
from math import isqrt
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from replay import HERE, ROUTE, ROW_HASH, ROUTE_HASH, require

LINE, GOAL = 53927534, (53927703, 59097070)
DIRECTIONS = [(i,j) for i in range(-6,7) for j in range(-6,7)
              if 0 < i*i+j*j <= 36 and (i+j)%2 == 0]


def positive(work):
    # Travel forwards. Keep a jump only if we can still finish with
    # the minimum number of changes promised at the current point.
    costs = {}
    with (work/"group.txt").open() as f:
        for line in f:
            x, y, d = map(int, line.split())
            costs[x,y] = d
    starts = sorted((x,y) for (x,y),d in costs.items() if x*x+y*y <= 80000006**2 and d == 7)
    require(len(starts) == 41, "start count")
    queue = deque(starts)
    previous = {p: None for p in starts}
    while queue:
        p = queue.popleft()
        if p == GOAL:
            break
        for dx,dy in DIRECTIONS:
            q = p[0]+dx,p[1]+dy
            change = (p[0] < LINE) != (q[0] < LINE)
            if q not in previous and q in costs and costs[q]+change == costs[p]:
                previous[q] = p
                queue.append(q)
    p, path = GOAL, []
    while p is not None:
        path.append(p)
        p = previous[p]
    path.reverse()
    outer = 1+isqrt(sum(a*a for a in GOAL))
    require(outer == 80004131 and len(path) == 2076, "route geometry")
    doc = dict(schema_version=1, region="full-octant", k_sq=36, r_inner=80000000, r_outer=outer,
               path=[dict(a=x,b=y) for x,y in path])
    return (json.dumps(doc, separators=(",",":"))+"\n").encode("ascii")


def negative(work):
    # One bit set per level. Each row has seven 3,000-bit fields. Fill
    # each 40-bit hint with a 12-bit column and one small divisor.
    hints = defaultdict(list)
    with (work/"divisors.txt").open() as f:
        for line in f:
            y, x, divisor = map(int, line.split())
            hints[y].append((x,divisor))
    masks = (work/"sets.bin").read_bytes()
    require(len(masks) == 5400*3000, "mask geometry")
    rows = []
    tables = [bytes(49 if i & (1<<d) else 48 for i in range(256)) for d in range(7)]
    for j in range(5400):
        row = masks[3000*j:3000*(j+1)]
        r = 0
        for d, table in enumerate(tables):
            r |= int(row.translate(table)[::-1], 2) << (d*3000)
        a = 0
        for x,v in reversed(hints[j]):
            a = (a<<40)+(v<<12)+x
        if not r and not a:
            continue
        y = j+59091900
        low = max(6, 1+isqrt(80000006**2-y*y)-53926200)
        rows.append(f"{y} {r:#x} {low} {len(hints[j])} {a:#x}\n")
    return "".join(rows).encode("ascii")


def run(save):
    with TemporaryDirectory(prefix="tileop-rebuild-") as tmp:
        work = Path(tmp).resolve()
        binary = work/"propose"
        subprocess.run([os.environ.get("CXX", "c++"), "-std=c++17", "-O3",
                        str(HERE/"make.cpp"), "-o", str(binary)], check=True, cwd=work)
        subprocess.run([str(binary)], check=True, cwd=work)
        route = positive(work)
        rows = negative(work)
    require(sha256(route).hexdigest() == ROUTE_HASH, "walk changed")
    require(sha256(rows).hexdigest() == ROW_HASH, "rows changed")
    if save:
        save.mkdir(parents=True, exist_ok=False)
        (save/"walk.json").write_bytes(route)
        (save/"rows.xz").write_bytes(lzma.compress(rows, preset=4))
    require(ROUTE.read_bytes() == route, "different saved walk")
    require(lzma.decompress((HERE/"rows.xz").read_bytes()) == rows, "different saved rows")
    print("PASS The entire walk and all the decompressed row data agree.")
    print("Run replay.py for the proof.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--save", type=Path, help="keep both inputs in a new directory")
    args = parser.parse_args()
    require(not args.save or not args.save.exists(), "choose a new directory")
    run(args.save)
