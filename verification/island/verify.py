# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Replay the island cut and match it to the two recorded walks."""

import argparse
import gzip
from hashlib import sha256
import json
from math import isqrt, prod
import os
from pathlib import Path
from runpy import run_path
import subprocess
from tempfile import TemporaryDirectory

from outline import CUT, Point, contains, decode, intervals

HERE = CUT.parent
REPO = HERE.parents[1]
SEED = (40589, 66869520)
SHORT = "a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146"
LONG = "85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779"


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def inventory() -> None:
    names = {"axis-branch.json", "checked.json", "composite-seed.json", "island.cut",
             "upper.json", "primes.json", "pseudoprimes.json", "from-tip.txt", "neighbours.txt",
             "to-c.txt", "to-seed.txt"}
    for line in (HERE / "SHA256SUMS").read_text().splitlines():
        digest, name = line.split()
        require(name in names, "unexpected or repeated file name")
        names.remove(name)
        require(sha256((HERE / name).read_bytes()).hexdigest() == digest, f"invalid hash of {name}")
    require(not names, "incomplete inventory")


def build(tmp: Path, name: str) -> Path:
    output = tmp / name
    command = [os.environ.get("CXX", "c++"), "-O3", "-std=c++17"]
    if name in ("generate", "measure"):
        command.append("-pthread")
    subprocess.run([*command, str(HERE / f"{name}.cpp"), "-o", str(output)], check=True)
    return output


def geometry(points: list[Point]) -> None:
    require(all(type(x) is int and type(y) is int and 0 <= x < y for x, y in points),
            "unexpected coordinate in the folded strip")
    require(len(set(points)) == len(points), "point repeated")
    require(all(0 < (x - u)**2 + (y - v)**2 <= 36
                for (x, y), (u, v) in zip(points, points[1:])), "invalid jump")


def route(digest: str, size: int, width: int) -> list[Point]:
    file = REPO / "paper/evidence/supplement/measurements" / (digest + ".path.gz")
    raw = gzip.decompress(file.read_bytes())
    require(sha256(raw).hexdigest() == digest, "route differs from checked walk")
    obj = json.loads(raw)
    require((obj["k_sq"], obj["r_inner"], obj["r_outer"]) == (36, 66869528, 66869528 + width),
            "wrong annulus")
    points = [(p["a"], p["b"]) for p in obj["path"]]
    require(len(points) == size and points[0] == SEED, "walk length or seed")
    geometry(points)
    return points


def certify_branch(points: list[Point]) -> None:
    """Check elementary Lucas primality certificates for the branch."""
    values = {x*x + y*y if x else y for x, y in points}
    require(all(x or y % 4 == 3 for x, y in points), "axis condition")
    # The Lean witness generator proposes factorizations and primitive roots.
    # Recheck the complete recursion with Python's unbounded integers here.
    lucas = run_path(str(REPO / "formal/paths/verify.py"))["lucas"]
    certified = set()
    for n, (a, factors) in sorted(lucas(values).items()):
        require(n >= 2 and prod(factors) == n - 1 and set(factors) <= certified,
                "incomplete recursive factorization")
        require(pow(a, n - 1, n) == 1 and
                all(pow(a, (n - 1) // q, n) != 1 for q in set(factors)), "Lucas witness")
        certified.add(n)
    require(values <= certified, "missing primality certificates")


def branch(long: list[Point], file: Path = HERE / "axis-branch.json") -> list[Point]:
    data = json.loads(file.read_bytes())
    points = [tuple(p) for p in data["branch"]]
    geometry(points)
    require(data["route_index"] == 43532 and len(points) == 92, "branch identifier")
    require(points[0] == long[43532] == (310, 66903267), "wrong branch junction")
    require(points[-1] == (0, 66903163), "wrong axis endpoint")
    require(set(long).intersection(points) == {points[0]}, "unexpected second intersection")
    sites = set(long).union(points)
    require(len(sites) == 62727 and {p for p in sites if not p[0]} == {points[-1]},
            "wrong folded count or axis intersection")
    require(len(sites | {(-x, y) for x, y in sites}) == 125453, "wrong reflected count")
    certify_branch(points)
    return points


def rejecting_base(n: int) -> int | None:
    """Independent modular arithmetic for the listed composite examples."""
    d = n - 1
    while d % 2 == 0:
        d //= 2
    for base in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if pow(base, d, n) == 1:
            continue
        t = d
        while t < n - 1 and pow(base, t, n) != n - 1:
            t *= 2
        if t == n - 1:
            return base
    return None


def measurements(repeat: bool) -> None:
    """Check the larger graph and prime graph records and the composite examples."""
    upper = json.loads((HERE / "upper.json").read_bytes())
    exact = json.loads((HERE / "primes.json").read_bytes())
    rows = json.loads((HERE / "pseudoprimes.json").read_bytes())
    for record in (upper, exact):
        for field, value in {"k_sq": 36, "x_last": 107871, "x_limit": 107871, "y_lo": 66845884,
                             "y_hi": 66960022, "seed": list(SEED), "cutoff": 4096,
                             "lattice": 107872 * 114139}.items():
            require(record[field] == value, f"unexpected {field}")
        require(record["isolated"] and not any(record[f"exit_{k}"] for k in ("low", "high", "right")),
                "component not closed")
        require(record["left"][0] == 0 and record["right"][0] <= record["x_last"] - 6
                and record["bottom"][1] >= record["y_lo"] + 6
                and record["top"][1] <= record["y_hi"] - 6, "insufficient margins")
        require(0 < record["component_axis"] <= record["seed_component"] <= record["vertices"],
                "component size")
        for key, point in (("min_norm_sq", "nearest"), ("max_norm_sq", "farthest")):
            x, y = record[point]
            require(record[key] == x*x + y*y, "extremal norm")
    require(exact["seed_component"] <= upper["seed_component"], "upper bound")
    require(exact["axis"] == upper["axis"] and exact["fermat_tests"] == upper["fermat_tests"]
            and exact["fermat_pass"] + exact["axis"] == upper["vertices"], "filter counts")
    require(len(rows) == exact["pseudoprimes"] == upper["vertices"] - exact["vertices"],
            "pseudoprime count")
    require(len({(p["x"], p["y"]) for p in rows}) == len(rows), "duplicate composite")
    lines = []
    for p in rows:
        x, y, n, fs, a = (p[k] for k in ("x", "y", "n", "factors", "witness"))
        require(0 < x <= exact["x_last"] and exact["y_lo"] <= y <= exact["y_hi"], "outside box")
        require(n == x*x + y*y and len(fs) >= 2 and min(fs) > 1 and prod(fs) == n, "factorization")
        require(all(n % d for d in range(2, 4097)) and pow(2, n - 1, n) == 1, "Fermat survivor")
        require(rejecting_base(n) == a, "first strong witness")
        lines.append(f"pseudoprime x={x} y={y} n={n} witness={a}")
    other = json.loads((HERE / "composite-seed.json").read_bytes())
    require(other == {**upper, "seed": [28769, 66947160]}, "different upper component")
    require(any((p["x"], p["y"]) == (28769, 66947160) for p in rows), "missing composite seed")
    require(upper["seed_component"] == exact["seed_component"] + 1, "folded size gap")
    size = 2 * exact["seed_component"] - exact["component_axis"]
    print(f"PASS measurement records. The reflected count from these records is {size:,}.")
    if not repeat:
        print("Use --census to repeat the rectangle searches.")
        return
    with TemporaryDirectory(prefix="moat-measure-") as temp:
        exe = build(Path(temp), "measure")
        for mode in ("upper", "primes"):
            print(f"Repeating {mode}. This scans over twelve billion sites.", flush=True)
            run = subprocess.run([exe, "--" + mode], capture_output=True, check=True)
            require(run.stdout == (HERE / f"{mode}.json").read_bytes(), f"{mode} replay")
            observed = [s for s in run.stderr.decode().splitlines() if s.startswith("pseudoprime ")]
            require(observed == (lines if mode == "primes" else []), "rejected sites")
            print(f"PASS {mode} replay.")
        print("Repeating the larger graph search from the composite.", flush=True)
        args = ["107871", "66845884", "66960022", "28769", "66947160"]
        new = subprocess.check_output([exe, "--upper", *args], stderr=subprocess.PIPE)
        require(new == (HERE / "composite-seed.json").read_bytes(), "composite seed replay")
        print("PASS the same extremal points are reached from the composite.")


def adjacent(columns) -> None:
    """Both orders occur even on consecutive Gaussian prime norms."""
    def coords(name: str) -> list[Point]:
        points = []
        for row in (HERE / name).read_text().splitlines():
            x, y = map(int, row.split())
            require(0 < x < y, "expected a prime off the axes")
            points.append((x, y))
        return points

    a, b, c, d = coords("neighbours.txt")
    tree = coords("from-tip.txt")
    require(len(tree) == 422 and tree[0] == (33129139, 58086090), "wrong tree")
    require((tree[416], tree[421]) == (a, d), "wrong destinations")
    geometry(tree[:417])
    geometry(tree[:416] + tree[417:])
    geometry([a] + tree[415:416] + tree[417:])
    to_c, to_seed = coords("to-c.txt"), coords("to-seed.txt")
    for road, end, size in ((to_c, c, 6752), (to_seed, SEED, 3424)):
        geometry(road)
        require((len(road), road[0], road[-1]) == (size, b, end), "wrong island road")
        require(all(contains(columns, p) for p in road), "missing inside square")
    require(to_c[:195] == to_seed[:195] and len(set(to_c) & set(to_seed)) == 195,
            "wrong common prefix")
    certify_branch(tree + to_c + to_seed)
    require(not any(contains(columns, p) for p in tree), "walk enters the drawing")

    for (x, y), (u, v) in ((a, b), (c, d)):
        n, m = x*x + y*y, u*u + v*v
        require(n % 4 == 1 and m == n + 4, "expected consecutive possible norms")
        require((x-u)**2 + (y-v)**2 > 34_000_000**2, "too close on the map")
        # sqrt(m) - sqrt(n) = 4 / (sqrt(n) + sqrt(m)).
        require(4 * 10**8 < 6 * isqrt(n), "not close enough in radius")
    print("PASS two pairs, each four apart in squared norm, in opposite orders.")
    print("A to D in six jumps. B to C in 6,751 and B to the original seed in 3,423.")
    print("The walks of 416 and 420 jumps both start at the proposed endpoint.")
    print("To get there from (1,1) use the separate origin walk.")


def replay(rebuild: bool) -> None:
    inventory()
    expected = (HERE / "checked.json").read_bytes()
    with TemporaryDirectory(prefix="moat-island-") as temp:
        tmp = Path(temp)
        checker = build(tmp, "check_cut")
        actual = subprocess.check_output([checker, CUT])
        require(actual == expected, "cut check differs from checked.json")
        result = json.loads(actual)
        require(result["result"] == "SEPARATED" and tuple(result["seed"]) == SEED, "cut result")
        print(f"PASS cut. {result['outside_pairs_from_retained']:,} outgoing pairs checked.")
        if rebuild:
            generator = build(tmp, "generate")
            other = tmp / "rebuilt.cut"
            subprocess.run([generator, "29891", "66960014", "40589", "66869520", other], check=True)
            require(other.read_bytes() == CUT.read_bytes(), "generated outline differs")
            print("PASS generator. Rebuilt the same bytes.")

    short = route(SHORT, 42908, 32768)
    long = route(LONG, 62636, 65536)
    side = branch(long)
    columns = decode()
    adjacent(columns)
    require(sum(len(ys) // 2 for ys in columns.values()) == result["intervals"], "interval count")
    require(sum(b - a for _, a, b in intervals(columns)) == result["area"], "cut area")
    require(all(contains(columns, p) for walk in (short, long, side) for p in walk), "point outside")
    print("PASS both recorded walks and the axis branch lie inside the cut.")
    print("PASS 91 jumps to the axis and 125,453 distinct sites after reflection.")
    sites = set(long).union(side)
    require(short[:-30] == long[:len(short)-30] and not sites.intersection(short[-30:]),
            "expected exactly thirty new sites on the shorter route")
    sites.update(short)
    require(len(sites | {(-x, y) for x, y in sites}) == 125513, "combined reflected count")
    print("PASS adding the shorter walk gives 125,513 distinct sites after reflection.")
    print("Check primality of both recorded walks with paper/evidence/supplement/verify.py --walks.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rebuild", action="store_true", help="also regenerate the outline")
    parser.add_argument("--census", action="store_true", help="repeat all three rectangle searches")
    options = parser.parse_args()
    replay(options.rebuild)
    measurements(options.census)
