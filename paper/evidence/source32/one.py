# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Reconstruct the ownership counts for tile (0, 6) in the §D.5 census without the GPU sieve."""
from __future__ import annotations

import gzip
from hashlib import sha256
import json
from math import isqrt
from pathlib import Path

HERE = Path(__file__).resolve().parent


def require(condition, message):
    if not condition:
        raise ValueError(message)


def prime(n):
    if n < 2 or not n % 2:
        return n == 2
    return all(n % d for d in range(3, isqrt(n)+1, 2))


def norm(a, b):
    return a*a+b*b


def seen(a, b):
    # For K = 32 the margin is five. The entire clipped halo is
    # between the two circles even for the smallest relevant run.
    if not 0 <= a <= b:
        return False
    n = norm(a,b)
    require(101**2 < n < 2048**2, "outside the shell")
    return prime(n) if a else b % 4 == 3 and prime(b)


def components(points):
    steps = [(x,y) for x in range(-5,6) for y in range(-5,6) if 0<norm(x,y)<=32]
    unvisited = set(points)
    while unvisited:
        group = [unvisited.pop()]
        for a,b in group:
            for x,y in steps:
                q = a+x, b+y
                if q in unvisited:
                    unvisited.remove(q)
                    group.append(q)
        yield set(group)


def votes():
    halo = {(a,b) for a in range(-5,262) for b in range(1531,1798) if seen(a,b)}
    owner = {(a,b) for a,b in halo if a<256 and 1536<=b<1792}
    # No radius mark is possible here. Only groups with ports are kept.
    require(all((101+6)**2 < norm(a,b) < (2048-6)**2 for a,b in halo), "collar")
    trees = sorted(components(halo), key=lambda g:min((b,a) for a,b in g))
    require(len(halo)==6029 and len(owner)==5644 and len(trees)==3, "tile population")
    require(trees[0]=={(5,1532),(0,1531),(2,1533),(6,1531)} and not owner & trees[0],
            "shared group owns no prime")
    require(trees[2]=={(242,1655)} and trees[1]&owner==owner-trees[2], "unreported prime")
    lists = []
    for f,value in enumerate((1536,1792,0,256)):
        across = 1 if f<2 else 0
        points = {p for p in halo if abs(p[across]-value)<=5}
        ports = sorted(components(points),
                       key=lambda port:min((v[1-across],v[across]) for v in port))
        lists.append([next(i for i,g in enumerate(trees,1) if port<=g) for port in ports])
    require(lists==[[1,2,2],[2,2,2],[1,2,2,2,2,2,2,2],[2,2]],"list order")
    omitted = trees[2]
    near = min((norm(a-242,b-1655),a,b) for a,b in halo-omitted)
    require(near==(34,237,1652), "nearest point")
    key = max((norm(a,b)<<16)+(a<<8)+(b-1536) for a,b in (trees[1]&owner))
    require(key==214446767871 and (key>>16,key>>8&255,key&255)==(3272197,254,255),
            "maximum")
    return len(owner),len(trees[1]&owner),key,lists


def main():
    n,m,k,lists = votes()
    radii = []
    for p in sorted((HERE/"measurements").glob("*.census.gz")):
        contents = gzip.decompress(p.read_bytes())
        require(sha256(contents).hexdigest()==p.name.split(".")[0],p.name)
        data = json.loads(contents)
        require((data["r_inner"],data["k_sq"])==(101,32), "geometry")
        for s in data["samples"]:
            if (s["i"],s["j"])!=(0,6):
                continue
            require((s["owned"],s["inner"],s["bad"],s["reserved"])==(n,0,0,0), "totals")
            require(s["count"]==[0,m]+[0]*126 and s["max_key"]==[0,k]+[0]*126,"group table")
            radii.append(data["r_outer"])
    require(sorted(radii)==[2048,8192,2823061], "record selection")
    # Compare all four lists with the corresponding recorded sample fields.
    selected = []
    for directory in [HERE/"measurements",HERE.parent/"release/measurements"]:
        for p in sorted(directory.glob("*.samples.gz")):
            contents = gzip.decompress(p.read_bytes())
            require(sha256(contents).hexdigest()==p.name.split(".")[0],p.name)
            for row in map(json.loads,contents.splitlines()):
                if row["k_sq"]==32 and (row["tile"]["i"],row["tile"]["j"])==(0,6):
                    packet = row["tileop"]
                    require(packet["n"]==list(map(len,lists)) and
                            packet["face_groups"]==sum(lists,[])+[0]*176,p.name)
                    selected.append(row["r_outer"])
    require(sorted(selected)==sorted(radii), "sample selection")
    print("PASS (0,6) owns",n,"primes. Group 1 owns none. Group 2 owns",m,
          "and (242,1655) accounts for the difference.")
    print("PASS maximum",k,"at (254,1791), matching all three saved tables.")


if __name__ == '__main__':
    main()
