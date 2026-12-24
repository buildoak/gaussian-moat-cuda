"""Verify the three walks in the drawing and prove the two minima by finite searches.

Use only integer arithmetic and the small data file. Independent of the
large primality table, the captured tiles, the GPU and Lean. Nothing here
tests the performance of any of them.
"""
from __future__ import annotations

from itertools import product
import json
from math import prod
from pathlib import Path

HERE = Path(__file__).resolve().parent
FIRST = [(-1,38), (-5,40), (-11,40), (-15,42), (-19,44), (-19,48),
         (-23,52), (-22,57), (-18,59), (-13,62), (-8,61)]
LAST = [(6,59), (7,64), (12,67), (12,71), (10,73), (7,76), (3,74)]
NAME = (1,54)
GAP = [(-6,59), (-4,63), (1,60), LAST[0]]
FIVE, SEVEN = FIRST[0], LAST[-1]
MOVES = [(x,y) for x,y in product(range(-6,7), repeat=2) if 0 < x*x+y*y <= 36]


def require(ok, why):
    if not ok:
        raise ValueError(why)


def norm(p):
    a, b = 20_000_000+p[0], 70_206_976+p[1]
    require(0 < a < b, "point outside the open octant")
    return a*a+b*b


def check(data):
    certified = set()
    for n, a, factors in data["lucas"]:
        require(type(n) is int and type(a) is int and 0 < a < n and n not in certified,
                "invalid Lucas input")
        require(all(type(q) is int and q in certified for q in factors), "unproved factor")
        require(prod(factors) == n-1, "incomplete factorization")
        require(pow(a,n-1,n) == 1, "failed power test")
        for q in set(factors):
            require(pow(a,(n-1)//q,n) != 1, "order too small")
        certified.add(n)
    primes = set()
    for x,y in data["primes"]:
        require(type(x) is int and type(y) is int, "bad coordinates")
        require(norm((x,y)) in certified, "missing proof of primality")
        primes.add((x,y))
    missing = set()
    for x,y,d in data["omitted"]:
        require(all(type(v) is int for v in (x,y,d)), "bad divisor record")
        n = norm((x,y))
        require(1 < d < n and n % d == 0, "invalid proper divisor")
        missing.add((x,y))
    require(len(primes) == len(data["primes"]) and len(missing) == len(data["omitted"])
            and not primes & missing, "duplicate or contradictory site")
    checked = set()

    def ball(p, r):
        require(p in primes, "start omitted")
        seen, layer = {p}, {p}
        checked.add(p)
        for _ in range(r):
            reached = {(x+i,y+j) for x,y in layer for i,j in MOVES}
            require(reached <= primes | missing, "unexamined landing")
            checked.update(reached)
            layer = (reached & primes) - seen
            seen.update(layer)
        return seen

    def path(steps):
        require(set(steps) <= primes and len(set(steps)) == len(steps), "invalid path site")
        require(all(73000000**2 <= norm(q) <= 73008192**2 for q in steps), "outside ring")
        jumps = [(u-x)**2+(v-y)**2 for (x,y),(u,v) in zip(steps,steps[1:])]
        require(all(0 < k <= 36 for k in jumps), "invalid jump")
        return jumps

    def shortest(steps, r, s, counts):
        require(len(path(steps)) == r+s+1, "wrong path length")
        a, b = ball(steps[0],r), ball(steps[-1],s)
        require((len(a),len(b)) == counts and not a & b, "the searches disagree")
        return len(steps)-1

    drawn = FIRST + GAP[:-1] + LAST
    saved = FIRST + GAP[1:-1] + LAST
    to_name = FIRST + GAP[1:-1] + [NAME]
    from_name = [NAME, (4,55)] + LAST
    require(len(path(drawn)) == 20 and NAME not in drawn, "wrong drawing")
    require(path(GAP) == [20,34,26] and (0,59) in missing, "wrong middle")
    require(NAME not in saved, "unexpected visit to the representative")
    whole = shortest(saved,9,9,(52,45))
    start = shortest(to_name,9,3,(52,18))
    finish = shortest(from_name,3,4,(18,14))
    require(len(path(to_name + from_name[1:])) == start+finish, "wrong join")
    require(checked == primes | missing, "unnecessary points")
    require((len(primes),len(missing),len(certified)) == (97,2609,578), "inventory")
    return whole, start, finish


if __name__ == "__main__":
    shortest, first, last = check(json.loads((HERE / "data.json").read_text()))
    print("PASS 97 primes, 2,609 composite sites. Every possible landing checked.")
    print(f"PASS {shortest} jumps. The drawing takes 20. A visit to the representative takes {first}+{last}.")
