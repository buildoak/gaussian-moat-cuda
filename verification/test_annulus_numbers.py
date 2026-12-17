"""Compare the native checkers with tiny Gaussian-prime graphs and open intervals."""

from itertools import combinations
import json
from math import isqrt
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
UF, BZ, CERT, POST = sys.argv[1:]


def require(value, message):
    if not value:
        raise AssertionError(message)


def run(tool, *args, status=0):
    proc = subprocess.run([tool, *map(str, args)], capture_output=True, text=True, timeout=10)
    require(proc.returncode == status,
            (tool, args, status, proc.returncode, proc.stdout, proc.stderr))
    return proc.stdout


def args(k, r, R):
    return ["--k-sq", k, "--r-inner", r, "--r-outer", R]


def prime(n):
    return n >= 2 and all(n % p for p in range(2, isqrt(n) + 1))


def norm(p):
    x, y = p
    return x*x + y*y


def points(R):
    return {(x, y) for y in range(R + 1) for x in range(y + 1)
            if (x and prime(norm((x, y)))) or (x == 0 and y % 4 == 3 and prime(y))}


def graph(k, r, R):
    vertices = {p for p in points(R) if r*r <= norm(p) <= R*R}
    neighbors = {p: set() for p in vertices}
    for p, q in combinations(vertices, 2):
        if norm((p[0]-q[0], p[1]-q[1])) <= k:
            neighbors[p].add(q)
            neighbors[q].add(p)
    # All n are integers. The upper/lower bounds are respectively floor/ceil.
    high = r*r + k + isqrt(4*r*r*k)
    low = 0 if R*R <= k else R*R + k - isqrt(4*R*R*k)
    unseen = set(vertices)
    count, verdict = 0, "MOAT"
    while unseen:
        stack = [unseen.pop()]
        component = set()
        while stack:
            v = stack.pop()
            component.add(v)
            for w in neighbors[v] & unseen:
                stack.append(w)
                unseen.remove(w)
        count += 1
        if min(map(norm, component)) <= high and max(map(norm, component)) >= low:
            verdict = "SPANNING"
    return len(vertices), sum(map(len, neighbors.values())) // 2, count, verdict


def test_graph():
    for k in (1, 2, 3, 4, 5, 10, 16, 26, 32, 36, 40, 81, 2**32-1):
        for r, R in ((1, 2), (1, 3), (1, 10), (2, 8), (3, 7), (7, 21),
                     (19, 24), (12, 37), (35, 47)):
            row = json.loads(run(UF, *args(k, r, R)))
            result = tuple(row[field] for field in
                           ("prime_count", "edge_count", "component_count", "verdict"))
            require(result == graph(k, r, R), (k, r, R, result))


def test_boundaries():
    # Scan all n against the original inequalities. No floor-root formula.
    norms = {norm(p) for p in points(80)}
    for k in (1, 2, 3, 4, 5, 8, 9, 13, 16, 26, 32, 34, 36, 40, 49, 50, 121):
        for r in range(isqrt(k-1)+1, isqrt(k-1)+10):
            for R in (r+1, r+11):
                def below_plus(n, a):
                    d = n - a - k
                    return d <= 0 or d*d <= 4*a*k

                def above_minus(n, b):
                    d = b + k - n
                    return d <= 0 or d*d <= 4*b*k

                A, B = r*r, R*R
                inner = [n for n in range(4*A+1) if below_plus(n, A)
                         and not below_plus(n, A-1)]
                outer = [n for n in range(B+1) if above_minus(n, B)
                         and not above_minus(n, B+1)]
                bad = norms.intersection(inner + outer)
                text = run(BZ, *args(k, r, R), status=int(bool(bad)))
                for zone, expected in (("I", inner), ("O", outer)):
                    match = re.search(rf"BZ_{zone}: candidate_count=(\d+) candidates=(\[.*\])", text)
                    require(match and int(match[1]) == len(expected) and
                            json.loads(match[2]) == expected, (k, r, R, expected, text))
    for k, r, R in ((40, 855000001, 855262145), (2**32-1, 2**32-65536, 2**32-1)):
        a, b = r*r, R*R
        left = list(range(a+k+isqrt(4*k*(a-1)), a+k+isqrt(4*k*a)+1))
        right = list(range(b+k-isqrt(4*k*b), b+k-isqrt(4*k*(b+1))+1))
        # This check concerns only the endpoints. They need not be prime free.
        proc = subprocess.run([BZ, *map(str, args(k, r, R))],
                              capture_output=True, text=True, timeout=10)
        require(proc.returncode in (0, 1), proc.stderr)
        actual = re.findall(r"candidates=(\[.*\])", proc.stdout)
        require(list(map(json.loads, actual)) == [left, right], (proc.stdout, left, right))
    j = json.loads(run(BZ, *args(40, 855000001, 855262145), "--json"))
    require(j["sqrt_k"] is None and j["bz_clean"], j)


def test_malformed():
    for tool in (UF, BZ):
        for k in (0, "1.0", "+1", " 1", "-1", "", 2**32+1, 2**64, 2**64+36):
            run(tool, *args(k, 35, 47), status=2)
        run(tool, "--r-inner", 35, "--r-outer", 47, status=2)
        run(tool, *args(36, 2**32-10, 2**32), status=2)
    run(UF, *args(1, 1, 3), "--max-primes", 2, status=2)
    run(BZ, *args(36, 1, 3), status=2)
    run(BZ, *args(36, 2**32-2, 2**32-1), status=2)
    with TemporaryDirectory() as tmp:
        test = Path(tmp) / "check.json"
        seed = ROOT / "postflight/fixtures/span-proof-pass.json"
        cert = json.loads((ROOT / "fixtures/span_cert/minimal-valid.json").read_text())
        cert.update(k_sq=1, r_inner=1, r_outer=3, path=[dict(a=1, b=1), dict(a=1, b=2)])
        test.write_text(json.dumps(cert))
        run(CERT, test)
        cert.update(k_sq=36, r_inner=101, r_outer=4000000000,
                    path=[dict(a=0, b=103), dict(a=2, b=103)])
        test.write_text(json.dumps(cert))
        run(CERT, test, status=1)
        for b in (4.5, 4.0, -1, "4", 2**63, True, None):
            data = json.loads(seed.read_text())
            data["span_certificate"]["path"][0]["b"] = b
            test.write_text(json.dumps(data))
            run(POST, test, status=1)
        data = json.loads(seed.read_text())
        path = data["span_certificate"]["path"]
        path.insert(0, path[0])
        test.write_text(json.dumps(data))
        run(POST, test, status=1)
        data = json.loads(seed.read_text())
        for block in data.values():
            if isinstance(block, dict) and "r_inner" in block:
                block["r_inner"] = 0
                if "width" in block:
                    block["width"] = block["r_outer"]
        test.write_text(json.dumps(data))
        run(POST, test, status=1)
        for key, value in (("k_sq", 2**32+36), ("r_outer", 2**32)):
            data = json.loads(seed.read_text())
            data["row"][key] = value
            test.write_text(json.dumps(data))
            run(POST, test, status=2)


if __name__ == "__main__":
    test_graph()
    test_boundaries()
    test_malformed()
    print("Small graphs, both bad zones, certificate and input limits agree.")
