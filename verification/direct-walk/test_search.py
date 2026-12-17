# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the C++ searches against trial division and a small all-pairs graph."""

from collections import deque
from hashlib import sha256
import json
from math import isqrt
import os
from pathlib import Path
import subprocess
import tempfile

from verify import (
    HERE, check_one_more, check_path, cutoff, match_tip, norm, point, require, search_options,
)


def trial(n):
    return n >= 2 and all(n % d for d in range(2, isqrt(n)+1))


def reference(tip, points, k, inner):
    """Minimum number of points in a walk under the tip's norm cap."""
    seen = {tip}
    todo = deque([(tip, 1)])
    while todo:
        p, length = todo.popleft()
        if norm(p) <= inner:
            return length
        for q in points:
            if q not in seen and norm(q) <= norm(tip) and (
                    (p[0]-q[0])**2 + (p[1]-q[1])**2 <= k):
                seen.add(q)
                todo.append((q, length+1))
    return None


def small_graphs(binary):
    cases, axes, exhausted = 0, 0, 0
    for r, R in ((7, 24), (16, 35), (31, 57), (550, 570)):
        points = [(a, b) for b in range(R+1) for a in range(b+1)
                  if r*r <= a*a+b*b <= R*R
                  and (trial(a*a+b*b) if a else b % 4 == 3 and trial(b))]
        for k in (36, 40):
            inner = r*r + k + isqrt(4*k*r*r)
            # (0, 563) has no neighbor of equal or smaller norm for either K.
            tips = [(0, 563)] if r == 550 else points
            for i, tip in enumerate(tips):
                if norm(tip) <= inner or (tip[0] and i % 5):
                    continue
                require(tip in points, "invalid control tip")
                expected = reference(tip, points, k, inner)
                cases += 1
                axes += tip[0] == 0
                exhausted += expected is None
                for mode in ((), ("--greedy",), ("--corridor", "128")):
                    test = subprocess.run([binary, *mode, "--k-sq", str(k),
                                           *map(str, (r, R, *tip, 64))], capture_output=True)
                    if expected is None:
                        require(test.returncode == 2 and not test.stdout, "false crossing")
                        continue
                    require(test.returncode == 0, f"missed path at {tip}: {test.stderr}")
                    doc = json.loads(test.stdout)
                    peak, _ = check_path(doc)
                    require(doc["k_sq"] == k and doc["r_inner"] == r and
                            doc["r_outer"] == min(R, cutoff(peak, k)) and
                            point(doc["path"][-1]) == tip, "wrong crossing")
                    length = len(doc["path"])
                    # The nonempty examples all fit inside one 128-square.
                    greedy = mode == ("--greedy",)
                    require(length >= expected and (greedy or length == expected), "wrong BFS length")
    require((cases, axes, exhausted) == (99, 14, 2), "changed small graph controls")
    print(f"PASS {cases} tips per order including {axes} axis tips and {exhausted} exhausted searches")


def starting_points(binary):
    """Reverse the whole question. From which dots can I get to any outer mark?"""
    total, dead = 0, 0
    for r, R in ((7, 24), (16, 35), (31, 57)):
        points = [(a, b) for b in range(R+1) for a in range(b+1)
                  if r*r <= a*a+b*b <= R*R
                  and (trial(a*a+b*b) if a else b % 4 == 3 and trial(b))]
        for k in (36, 40):
            starts = [p for p in points if norm(p) <= r*r+k+isqrt(4*k*r*r)]
            reached = {p: 1 for p in points if norm(p) >= R*R+k-isqrt(4*k*R*R)}
            todo = deque(reached)
            while todo:
                a, b = todo.popleft()
                for x, y in points:
                    if (x, y) not in reached and (x-a)**2+(y-b)**2 <= k:
                        reached[x, y] = reached[a, b]+1
                        todo.append((x, y))
            for p in starts:
                for flags in ((), ("--greedy",), ("--corridor", "128")):
                    args = [binary, "--outward", *flags, "--k-sq", str(k), *map(str, (r, R, *p))]
                    test = subprocess.run(args, capture_output=True)
                    if p not in reached:
                        require(test.returncode == 2 and not test.stdout, "false outward hit")
                        continue
                    require(test.returncode == 0, "missing hit for a reachable start")
                    doc = json.loads(test.stdout)
                    check_path(doc)
                    require(point(doc["path"][0]) == p and doc["r_outer"] == R, "wrong start or rim")
                    if flags != ("--greedy",):
                        require(len(doc["path"]) == reached[p], "wrong distance to rim")
                total += 1
                dead += p not in reached
    # B to an outer mark in one jump. The other case has nowhere to go.
    for p, r, R, status in [((12460244, 65698371), 66869521, 66869534, 0),
                            ((39409447, 53308602), 66294124, 66869534, 2)]:
        run = subprocess.run([binary, "--outward", *map(str, (r, R, *p))], capture_output=True)
        require(run.returncode == status, "unexpected large-radius control")
        if not status:
            doc = json.loads(run.stdout)
            check_path(doc)
            require(len(doc["path"]) == 2, "missed a single jump")
    print(f"PASS outward searches against {total} small starts ({dead} misses) and two large controls")


def large_radii(binary):
    args = ["--k-sq", "40", "855000001", "855262145"]
    for tip, count in [((97, 855000032), 7), ((400000111, 755662024), 24),
                       ((604500143, 604652768), 59), ((400000252, 755662277), 116)]:
        for mode in ((), ("--greedy",)):
            run = subprocess.run([binary, *mode, *args, *map(str, tip)],
                                 capture_output=True, check=True)
            raw = run.stdout
            doc = json.loads(raw)
            peak, inward = check_path(doc)
            match_tip("k40", doc, peak, tip)
            check_one_more(doc)
            if not mode:
                require(len(doc["path"]) == count, "wrong BFS length")
            if count == 116:
                require(point(doc["path"][0]) == (400000098, 755661917), "wrong start")
                expanded, length, back = (251, 124, 13) if mode else (3210, 116, 10)
                require(f"expanded={expanded} ".encode() in run.stderr and
                        (len(doc["path"]), inward) == (length, back), "changed worked example")
                if mode:
                    require(sha256(raw).hexdigest() ==
                            "cbb49bb715f9c9209ab3b8d5bc55bd336279c61352fde89604e4af1a590b49b4",
                            "changed example bytes")
    for opts, y, code, reason in [
            ([], 755662278, 1, "composite"),
            (["--max-expanded", "1"], 755662277, 3, "expansion limit"),
            (["--max-points", "1"], 755662277, 3, "output length limit")]:
        result = subprocess.run([binary, *opts, *args, "400000252", str(y)],
                                capture_output=True, text=True)
        require(result.returncode == code and reason in result.stderr and not result.stdout,
                "invalid failure behavior")
    print("PASS four K=40 examples in both orders, wider collars and failure modes")


def build(source, dest):
    subprocess.run([os.environ.get("CXX", "c++"), "-std=c++17", "-O3", "-Wall", "-Wextra",
                    "-Werror", "-Wconversion", "-Wshadow", source, "-o", dest], check=True)


def corridors(binary, folder):
    def run(tip, side, *limits, program=binary):
        return subprocess.run([program, "--k-sq", "40", "--corridor", str(side), *limits,
                               "855000001", "855262145", *map(str, tip)], capture_output=True)

    tips = [(97, 855000032), (400000111, 755662024), (604500143, 604652768),
            (400000252, 755662277)]
    for side in (128, 512, 2048, 4096, 8192):
        for tip in tips:
            result = run(tip, side)
            require(result.returncode == 0, result.stderr)
            doc = json.loads(result.stdout)
            peak, _ = check_path(doc)
            match_tip("k40", doc, peak, tip)
            check_one_more(doc)
            require(search_options(40, doc["source"]) == ["--corridor", str(side)],
                    "corridor replay would select a different search")

    # The first pass on this tip takes exactly 251 expansions. Limiting the
    # whole search to 252 should leave just one expansion for the second pass.
    for side, flags, status in [
            (64, (), 1), (8193, (), 1), (128, ("--greedy",), 1),
            (512, ("--max-expanded", "251"), 3), (512, ("--max-expanded", "252"), 3),
            (512, ("--max-points", "1"), 3)]:
        test = run(tips[-1], side, *flags)
        require(test.returncode == status and not test.stdout, "invalid corridor failure")

    # Make a temporary build in which the screen admits every point.
    # The final prime check must catch a composite and retry with exact tests.
    original = (HERE/"reverse36.cpp").read_text(encoding="utf-8")
    anchor = "static bool candidate(Point p) {"
    require(original.count(anchor) == 1, "cannot locate the candidate screen")
    altered = folder/"admit_all.cpp"
    altered.write_text(original.replace(anchor, anchor+"\n    if (p.a >= 0) return true;"),
                       encoding="utf-8")
    build(altered, folder/"admit_all")
    broken = run(tips[0], 512, program=folder/"admit_all")
    expected = run(tips[0], 512)
    require(broken.returncode == 0 and b"Restarting" in broken.stderr and
            broken.stdout == expected.stdout, "failed to recover from a composite")
    print("PASS 20 corridor walks, six guards and recovery from a false prime")


def main():
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp)
        for source in ("test_math", "reverse36"):
            build(HERE/f"{source}.cpp", folder/source)
        subprocess.run([folder/"test_math"], check=True)
        small_graphs(folder/"reverse36")
        starting_points(folder/"reverse36")
        large_radii(folder/"reverse36")
        corridors(folder/"reverse36", folder)


if __name__ == "__main__":
    main()
