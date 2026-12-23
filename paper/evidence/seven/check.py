# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check all exclusions by row operations and extract seven neighbourhoods."""
from __future__ import annotations
from pathlib import Path
from math import isqrt
from hashlib import sha256
import argparse
import sys
import json
import lzma

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent/"release"))
from repeats import prime

X, Y, WIDTH, HEIGHT = 53926200, 59091900, 3000, 5400
CUT = 53927534
TARGET = (53927703, 59097070)
JUMPS = (378, 430, 437, 440, 520, 753, 1996)
DELTAS = [(u,v) for v in range(6,-7,-1) for u in range(-6,7) if 0 < u*u+v*v <= 36]
LEFT = (1<<(CUT-X))-1
ALL = (1<<WIDTH)-1
RIGHT = ALL ^ LEFT
EMPTY = (0,)*7


def need(ok, msg):
    if not ok:
        raise ValueError(msg)


def walk():
    doc = json.loads((HERE/"walk.json").read_text())
    need([doc["k_sq"],doc["r_inner"],doc["r_outer"]] == [36,80000000,80004131], "ring")
    path = [(p["a"],p["b"]) for p in doc["path"]]
    need(len(path) == len(set(path)) == 2076 and path[-1] == TARGET, "walk")
    cut = []
    for i,(x,y) in enumerate(path):
        n = x*x+y*y
        need(0 < x < y and 80000000**2 <= n <= 80004131**2 and prime(n), "landing")
        if i:
            a,b = path[i-1]
            need(0 < (x-a)**2+(y-b)**2 <= 36, "jump")
            if (a<CUT) != (x<CUT):
                cut.append(i)
        else:
            need(n <= 80000006**2, "starting collar")
    need(tuple(cut) == JUMPS, "changes")
    return path


def decode(raw):
    masks, holes = {}, {}
    for line in raw.decode("ascii").splitlines():
        y, m, low, count, code = line.split()
        y, m, count, code = int(y),int(m,16),int(count),int(code,16)
        need(Y <= y < Y+HEIGHT and y not in masks and 0 <= m < (1<<(7*WIDTH)), "row")
        need(0 <= count <= WIDTH and 0 <= code < (1<<(40*count)), "exclusions")
        # Compute the nearest set site directly, ignoring the supplied lower bound.
        bits = tuple((m>>(WIDTH*k)) & ALL for k in range(7))
        masks[y] = bits
        for k,b in enumerate(bits):
            if b:
                need(b & (LEFT if k%2 else RIGHT) == b, "wrong side")
                i = (b & -b).bit_length()-1
                need(i >= 6 and b.bit_length() <= WIDTH-6 and Y+6 <= y < Y+HEIGHT-6, "margin")
                need((X+i)**2+y*y > 80000006**2, "inside starting disk")
        row = {}
        for j in range(count):
            entry = (code>>(40*j)) & ((1<<40)-1)
            x, divisor = entry%4096, entry>>12
            n = (X+x)**2+y*y
            need(0 <= x < WIDTH and x not in row, "column")
            need(1 < divisor < n and n%divisor == 0, "invalid divisor")
            row[x] = divisor
        holes[y] = row
    return masks, holes


def exclusions(masks, holes):
    barred = {y: sum(1<<x for x in h) for y,h in holes.items()}
    x,y = TARGET
    need(masks[y][0] & (1<<(x-X)), "unmarked target")
    # Send possible jumps FROM a set row. Check each vertical distance
    # separately. Every prohibited landing needs its own divisor.
    seen = {}
    for y,sets in masks.items():
        for k,b in enumerate(sets):
            if not b:
                continue
            for dy in range(-6,7):
                z = y+dy
                spread = b
                for dx in range(1,isqrt(36-dy*dy)+1):
                    spread |= (b<<dx) | (b>>dx)
                to = masks.get(z, EMPTY)
                allowed = to[k]
                if k:
                    allowed |= to[k-1]
                allowed |= to[k+1] if k<6 else LEFT
                missing = spread & ~allowed
                need(missing & ~barred.get(z,0) == 0, f"unexplained jump from row {y} in set {k}")
                if missing:
                    seen[z] = seen.get(z,0) | missing
    need(seen == {y:b for y,b in barred.items() if b}, "unused explanations")
    return sum(b.bit_count() for b in seen.values())


def examples(path, masks, holes):
    cases = []
    for n,i in enumerate(JUMPS):
        x,y = path[i]
        level = 6-n
        need(masks[y][level] & (1<<(x-X)), "wrong starting set")
        cells = []
        for dx,dy in DELTAS:
            a,b = x+dx,y+dy
            cross = (a<CUT) != (x<CUT)
            options = [level] if not cross else [level-1,level+1]
            places = [k for k in options if 0 <= k <= 6 and
                      masks.get(b, EMPTY)[k] & (1<<(a-X))]
            tag = min(places) if places else (7 if cross and level == 6 else -1)
            d = holes.get(b,{}).get(a-X,0) if tag == -1 else 0
            need(d or tag >= 0, "no reason for rejection")
            cells.append([dx,dy,tag,d])
        cases.append(dict(jump=i,point=path[i],before=path[i-1],after=path[i+1],
                          level=level,cells=cells))
    need([-6,0,-1,5] in cases[2]["cells"], "missing point V")
    return cases


def main(save=False):
    path = walk()
    raw = lzma.decompress((HERE.parents[2]/"formal/seven/rows.xz").read_bytes())
    masks, holes = decode(raw)
    count = exclusions(masks, holes)
    need(count == 426644, "exclusion count")
    value = json.dumps(examples(path,masks,holes), separators=(",",":"))+"\n"
    file = HERE/"windows.json"
    if save:
        file.write_text(value)
    need(file.read_text() == value, "interactive example changed")
    print("PASS 2,076 primes. Changes at jumps", *JUMPS)
    print("PASS 7 sets, 426,644 proper divisors. No route with six changes.")
    print("Row SHA-256", sha256(raw).hexdigest())


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--write", action="store_true", help="regenerate the seven windows")
    main(ap.parse_args().write)
