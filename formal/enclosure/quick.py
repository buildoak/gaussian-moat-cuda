"""Can any of the other starts beat H? Check the drawing and one walk.

The input to this check is the list of 386 intervals. See
verification/compare-curves for the separate check against the original line.
All comparisons are on integers. Run with Python 3.10 or later.
"""

from hashlib import sha256
import json
from math import isqrt
from pathlib import Path

HERE = Path(__file__).resolve().parent
CURVES = HERE.parents[1] / "verification/compare-curves"
INTERVALS = "acb14aff1f2939e6186fcaa9ec2cb0aea0b07dd5ab9865a19ff5d1382166298a"

P = (39_436_262, 53_289_077)
Q = (39_436_265, 53_289_076)
LONE = (39_409_447, 53_308_602)
RUNNER = (39_409_466, 53_308_589)
COMMON = (39_409_739, 53_308_690)
MIDDLE = (39_409_741, 53_308_694)
H = (39_411_816, 53_311_081)
PEAK = 4_395_362_597_806_417
OUTER = 66_297_536
RADII = (66_294_371, 66_294_372, 66_294_373)


def require(ok, why):
    if not ok:
        raise ValueError(why)


def norm(point):
    x, y = point
    return x*x + y*y


def prime(n):
    """The twelve-base strong test for a 64-bit norm. Lean checks the
    walk separately using explicit primality certificates."""
    require(37 < n < 2**64, "norm outside the test range")
    if n % 2 == 0:
        return False
    odd = n - 1
    while odd % 2 == 0:
        odd //= 2
    for base in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        power = odd
        residue = pow(base, power, n)
        if residue == 1:
            continue
        while residue != n-1 and power < (n-1)//2:
            residue = residue*residue % n
            power *= 2
        if residue != n-1:
            return False
    return True


def starts(raw):
    """Recover the starts directly from the blue intervals, including P and Q."""
    sites = set()
    previous = 0
    lines = raw.splitlines()
    require(len(lines) == 386, "wrong number of intervals")
    for line in lines:
        x, lo, hi = map(int, line.split())
        require(previous < x and 6 < x < lo <= hi and norm((x, hi)) <= (RADII[-1]+6)**2,
                "invalid starting interval")
        require(len(sites) + hi-lo+1 <= 32_144, "too many sites")
        sites.update((x, y) for y in range(lo, hi+1))
        previous = x
    require(len(sites) == 32_144, "missing sites")
    require(sha256(raw).hexdigest() == INTERVALS, "different starting intervals")
    primes = sorted((p for p in sites if prime(norm(p))), key=norm)
    require(len(primes) == 1_030 and primes[:2] == [LONE, RUNNER], "wrong first primes")
    require([primes[i] for i in (970, 1006, 1011, 1022)] == [COMMON, P, MIDDLE, Q]
            and norm(P) < norm(MIDDLE) < norm(Q), "wrong order near P and Q")

    collars = [{p for p in primes if r*r <= norm(p) <= (r+6)**2} for r in RADII]
    require([len(s) for s in collars] == [54, 53, 62] and len(set.union(*collars)) == 81,
            "wrong collar counts")
    require([s & {P, Q} for s in collars] == [set(), {P}, {P, Q}], "P or Q in wrong collar")
    require(all(COMMON in s for s in collars) and MIDDLE not in collars[0]
            and MIDDLE in collars[1] & collars[2], "wrong start on the short walk")
    return sites, set(primes)


def columns(rows):
    """In a fixed column the largest norm of a positive interval is at the top."""
    A, B = {}, {}
    last = 6
    for x, inside, outside in rows:
        require(type(x) is int and last < x and outside, "bad column or order")
        last = x
        for spans in (inside, outside):
            require(type(spans) is list, "expected a list of intervals")
            previous = x
            for lo, hi in spans:
                require(type(lo) is type(hi) is int and previous+1 < lo <= hi,
                        "invalid, adjacent or overlapping intervals")
                require(norm((x, hi)) < 66_869_528**2, "outside the rim bound")
                previous = hi
        for _, hi in inside:
            n = norm((x, hi))
            require(n < PEAK or (n == PEAK and (x, hi) == H), "violates the bound at H")
        A[x], B[x] = inside, outside
    require(norm(H) == PEAK and contains(A, H), "H must attain the bound")
    return A, B


def contains(region, point):
    x, y = point
    return any(lo <= y <= hi for lo, hi in region.get(x, ()))


def cover(A, B, sites, primes):
    for p in sites:
        require(contains(B, p) == (p not in (P, Q)), f"wrong coverage at {p}")
    for p in primes - {P, Q}:
        require(contains(A, p), f"start outside A at {p}")


def jumps(A, B):
    """One interval per horizontal displacement. The check at dx = 0
    includes the zero displacement, so this also proves A is inside B."""
    count = 0
    for x, spans in A.items():
        for lo, hi in spans:
            for dx in range(-6, 7):
                dy = isqrt(36 - dx*dx)
                target = B.get(x+dx, ())
                require(any(a <= lo-dy and hi+dy <= b for a, b in target),
                        f"missing landing from {(x, lo, hi)} at dx = {dx}")
                count += 1
    require(count == 108_407, "unexpected number of expansions")


def margin(A, B, raw):
    """Read one proper divisor per site in B minus A, in increasing y order.
    Also check each norm independently by Fermat's little theorem.
    All sites are off the axes. A prime norm would give residue 1.
    """
    lines = raw.splitlines()
    require(len(lines) == len(B), "wrong number of divisor lines")
    total = gap = 0
    for (x, spans), line in zip(B.items(), lines, strict=True):
        ys = {y for lo, hi in spans for y in range(lo, hi+1)}
        total += len(ys)
        for lo, hi in A[x]:
            ys.difference_update(range(lo, hi+1))
        gap += len(ys)
        column, *divisors = map(int, line.split())
        require(column == x and len(divisors) == len(ys), f"wrong divisor row at {x}")
        for y, d in zip(sorted(ys), divisors, strict=True):
            n = x*x + y*y
            require(1 < d < n and n % d == 0, f"bad divisor {d} at {(x, y)}")
            require(pow(2, n-1, n) != 1, f"no exclusion at {(x, y)}")
    require(total == 3_083_693 and gap == 146_268, "wrong region sizes")


def read_path(raw):
    lines = raw.decode("ascii").splitlines()
    require(len(lines) == 1_428 and lines[0] == "x,y", "wrong road header or length")
    path = []
    for line in lines[1:]:
        x, y = map(int, line.split(","))
        path.append((x, y))
    return path


def road(path, A, primes):
    require(len(path) == len(set(path)) == 1_427, "wrong length or repeated position")
    require([path[i] for i in (0, 116, 117, 1426)] == [RUNNER, COMMON, MIDDLE, H],
            "wrong landmarks")
    require({RUNNER, COMMON, MIDDLE} <= primes, "start absent from the 386 intervals")
    for i, p in enumerate(path):
        require(contains(A, p), f"outside A at position {i}")
        require(prime(norm(p)), f"composite at position {i}")
        if i:
            dx = p[0] - path[i-1][0]
            dy = p[1] - path[i-1][1]
            require(0 < dx*dx + dy*dy <= 36, f"bad jump {i}")

    # The same road has three useful beginnings. Check the entire suffix
    # each time. A bound on its first position alone would be insufficient.
    values = list(map(norm, path))
    for i, r in ((0, 66_294_129), (116, 66_294_373), (117, 66_294_377)):
        require(r*r <= values[i] < (r+1)**2 and min(values[i:]) == values[i],
                f"wrong lower bound from position {i}")
    for r in RADII:
        require(r*r <= values[116] <= (r+6)**2, f"cannot start at 116 for radius {r}")
    require(max(values) == PEAK and (OUTER-6)**2 <= PEAK < (OUTER+1-6)**2,
            "wrong last integer outer radius")


def check():
    sites, primes = starts((CURVES / "below.txt").read_bytes())
    rows = json.loads((HERE / "shape.json").read_bytes())
    path = read_path((HERE / "road.csv").read_bytes())
    A, B = columns(rows)
    cover(A, B, sites, primes)
    jumps(A, B)
    margin(A, B, (HERE / "divisors.txt").read_bytes())
    road(path, A, primes)
    return rows, path


if __name__ == "__main__":
    check()
    print("386 intervals, 32,144 sites, 1,030 primes. The three collars have 54, 53 and 62.")
    print("81 distinct starts. All except P and Q are in A.")
    print("108,407 interval expansions stay in B. At each of the 146,268 sites in B minus A")
    print("the norm has a proper divisor and fails the base-2 Fermat test.")
    print(f"Only H = {H} attains the maximum norm {PEAK:,} in A.")
    print("1,426 jumps to H. From position 116 the last 1,310 work for all three collars.")
    print(f"The greatest integer outer radius for the enclosed starts is {OUTER:,}.")
