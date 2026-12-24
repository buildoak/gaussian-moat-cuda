# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Falsification controls using explicit lattice sets and all 112 directed steps."""

from functools import cache
import json
from math import isqrt
from pathlib import Path
import random
import subprocess
from tempfile import TemporaryDirectory
import unittest

from outline import CUT, Point, decode, intervals
from verify import HERE, LONG, SEED, branch, build, route

MOVES = [(a, b) for a in range(-6, 7) for b in range(-6, 7) if 0 < a*a + b*b <= 36]


def neighbors(x: int, y: int) -> set[Point]:
    return {(x + a, y + b) for a, b in MOVES if x + a >= 0}


@cache
def retained(x: int, y: int) -> bool:
    if not x:
        return y % 4 == 3 and all(y % n for n in range(2, isqrt(y) + 1))
    n = x*x + y*y
    return bool(n % 2 and pow(2, n - 1, n) == 1 and all(n % d for d in range(3, 80, 2)))


def outline(start: Point, steps: list[int]) -> bytes:
    data = bytearray((len(steps) + 3) // 4)
    for i, step in enumerate(steps):
        data[i // 4] |= step << (2 * (i % 4))
    x, y = start
    return f"gaussian-cut-v1 {x} {y} {len(steps)}\n".encode() + data


def patches(cells: set[Point]) -> bytes:
    """Circle each cell once. Connections traversed twice cancel in parity."""
    x0 = min(x for x, _ in cells)
    y0 = min(y for _, y in cells)
    moves = []
    for x, y in sorted(cells):
        moves += [0] * (x - x0) + [1] * (y - y0) + [0, 1, 2, 3]
        moves += [3] * (y - y0) + [2] * (x - x0)
    return outline((x0, y0), moves)


def explicit_cells(file: Path) -> set[Point]:
    return {(x, y) for x, lo, hi in intervals(decode(file)) for y in range(lo, hi)}


class CheckCut(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = TemporaryDirectory(prefix="island-test-")
        cls.addClassCleanup(cls.temp.cleanup)
        cls.dir = Path(cls.temp.name)
        cls.file = cls.dir / "small.cut"
        cls.checker = build(cls.dir, "check_cut")
        cls.measure = build(cls.dir, "measure")

    def invoke(self, seed: Point) -> subprocess.CompletedProcess:
        return subprocess.run([self.checker, self.file, *map(str, seed)],
                              capture_output=True, text=True, check=False)

    def compare(self, cells: set[Point], seed: Point):
        self.assertIn(seed, cells)
        result = self.invoke(seed)
        boundary = {p for p in cells if neighbors(*p) - cells}
        live = {p for p in boundary if retained(*p)}
        pairs = [(p, q) for p in live for q in neighbors(*p) - cells]
        if any(retained(*q) for _, q in pairs):
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("unresolved jump", result.stderr)
            return False
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(result.stdout)
        tested = boundary | {q for _, q in pairs}
        self.assertEqual(report["area"], len(cells))
        self.assertEqual(report["boundary_sites"], len(boundary))
        self.assertEqual(report["retained_inside_boundary"], len(live))
        self.assertEqual(report["outside_pairs_from_retained"], len(pairs))
        self.assertEqual(report["tested_sites"], len(tested))
        self.assertEqual(report["axis_tests"], sum(x == 0 for x, _ in tested))
        self.assertEqual(report["result"], "SEPARATED")
        return True

    def test_ragged_columns_holes_and_axis(self):
        rng = random.Random(66869520)
        self.assertEqual(len(MOVES), 112)
        results = set()
        for i in range(40):
            x0 = 0 if i % 2 else 1700 + i
            y0 = 66903000 + 30*i
            cells = {(x, y) for x in range(x0, x0 + rng.randrange(1, 30))
                     for y in range(y0, y0 + rng.randrange(1, 36)) if rng.randrange(6)}
            if i % 3 == 0:
                cells = {p for p in cells if not retained(*p)}
            self.file.write_bytes(patches(cells))
            self.assertEqual(explicit_cells(self.file), cells)
            results.add(self.compare(cells, min(cells)))
        self.assertEqual(results, {False, True})

    def test_small_rebuild_and_flood_fill(self):
        generator = build(self.dir, "generate")
        for sx, sy, tx, ty, count in [(2010, 66960017, 2036, 66960081, 390),
                                      (2070, 66960037, 2070, 66960037, 1)]:
            seed = sx, sy
            subprocess.run([generator, str(tx), str(ty), str(sx), str(sy), self.file],
                           check=True, capture_output=True)
            cells = explicit_cells(self.file)
            self.assertTrue(self.compare(cells, seed))
            stack = [seed]
            seen = {seed}
            while stack:
                for p in neighbors(*stack.pop()) - seen:
                    if retained(*p):
                        self.assertIn(p, cells)
                        stack.append(p)
                        seen.add(p)
            self.assertEqual(len(seen), count)

    def test_a_known_escape_and_the_folded_axis(self):
        for seed in (SEED, (0, 66903163)):
            self.file.write_bytes(patches({seed}))
            self.assertFalse(self.compare({seed}, seed))

    def test_exactly_six_is_a_jump(self):
        # Find an actual retained point whose sole retained neighbor is six away.
        for x in range(1700, 2200):
            for y in range(66960000, 66960100):
                if not retained(x, y):
                    continue
                others = [(u, v) for u, v in neighbors(x, y) if retained(u, v)]
                if len(others) == 1:
                    u, v = others[0]
                    if (x-u)**2 + (y-v)**2 == 36:
                        self.file.write_bytes(patches({(x, y)}))
                        self.assertFalse(self.compare({(x, y)}, (x, y)))
                        return
        self.fail("missing equality fixture")

    def test_damage_and_wrong_seed(self):
        good = CUT.read_bytes()
        header, body = good.split(b"\n", 1)
        start = (2070, 66960037)
        padded = outline(start, [0, 1, 2, 3, 0, 2])
        for bad in (b"", good[:-1], good + b"x", header + b"\n" + bytes([body[0] ^ 1]) + body[1:],
                    header + b"\0hidden\n" + body, header.replace(b" ", b"  ") + b"\n" + body,
                    b"other\n", outline(start, [0, 1, 1, 2]), outline(start, [0, 2, 0, 2]),
                    outline((0, 10), [0, 1, 2, 3]), padded[:-1] + bytes([padded[-1] | 128])):
            self.file.write_bytes(bad)
            self.assertNotEqual(self.invoke(start).returncode, 0)
        for bad in (good[:-1], good + b"x", b"", padded[:-1] + bytes([padded[-1] | 128]),
                    header + b"\0hidden\n" + body, header.replace(b" ", b"  ") + b"\n" + body):
            self.file.write_bytes(bad)
            with self.assertRaises(ValueError):
                decode(self.file)
        self.file.write_bytes(good)
        self.assertNotEqual(self.invoke((0, 0)).returncode, 0)

    def test_wrong_branch(self):
        points = route(LONG, 62636, 65536)
        data = json.loads((HERE / "axis-branch.json").read_bytes())
        for change in ({"route_index": 43531}, {"branch": data["branch"][::-1]},
                       {"branch": data["branch"][:-1] + [[0, 66903164]]}):
            file = self.dir / "altered.json"
            file.write_text(json.dumps({**data, **change}))
            with self.assertRaises(ValueError):
                branch(points, file)


    def test_two_rows_with_a_known_composite(self):
        exe = self.measure
        args = ["28770", "66947159", "66947160", "28770", "66947159"]
        upper = json.loads(subprocess.check_output([exe, "--upper", *args], stderr=subprocess.PIPE))
        strong = json.loads(subprocess.check_output([exe, "--primes", *args], stderr=subprocess.PIPE))
        self.assertEqual(upper["seed_component"], 6)
        self.assertEqual(strong["seed_component"], 5)
        self.assertEqual(upper["vertices"] - strong["vertices"], 1)
        self.assertEqual(strong["pseudoprimes"], 1)
        self.assertEqual(upper["farthest"], [28769, 66947160])
        self.assertEqual(strong["component_axis"], 0)
        self.assertIsNone(strong["component_axis_min"])
        self.assertFalse(upper["isolated"])
        self.assertFalse(strong["isolated"])

    def test_small_measurement_against_direct_search(self):
        exe = self.measure
        rng = random.Random(40589)
        for i in range(20):
            xmax, low = rng.randrange(6, 100), 66869500 + 500*i
            high = low + rng.randrange(30, 100)
            cells = {(x, y) for x in range(xmax + 1) for y in range(low, high + 1)
                     if retained(x, y) and (not x or all((x*x + y*y) % d for d in range(81, 4096, 2)))}
            seed = rng.choice(sorted(cells))
            # A small explicit graph, including sites beyond an early retirement.
            seen = {seed}
            queue = [seed]
            while queue:
                for p in (neighbors(*queue.pop()) & cells) - seen:
                    seen.add(p)
                    queue.append(p)
            args = [str(n) for n in (xmax, low, high, *seed)]
            data = json.loads(subprocess.check_output([exe, "--upper", *args], stderr=subprocess.PIPE))
            self.assertEqual(data["seed_component"], len(seen))
            self.assertEqual(data["component_axis"], sum(x == 0 for x, _ in seen))
            self.assertEqual(data["min_norm_sq"], min(x*x + y*y for x, y in seen))
            self.assertEqual(data["max_norm_sq"], max(x*x + y*y for x, y in seen))
            self.assertEqual(data["exit_low"], min(y for _, y in seen) < low + 6)
            self.assertEqual(data["exit_high"], max(y for _, y in seen) > high - 6)
            self.assertEqual(data["exit_right"], max(x for x, _ in seen) > xmax - 6)


if __name__ == "__main__":
    unittest.main()
