# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Compare the visit counts to a dictionary and the shortened walk to a stack."""

import collections
import csv
import json
from pathlib import Path
import random
import subprocess
import sys
import tempfile
import unittest

import visits

engine = None


def encode(path, boundaries):
    rows = [0, *boundaries, len(path) - 1]
    buf = f"40 {len(rows)-1} {len(path)}\n".encode()
    where = [(0, 0)]
    for j, (a, b) in enumerate(zip(rows, rows[1:])):
        delta = [(u - x, v - y) for (x, y), (u, v) in zip(path[a:b], path[a + 1 : b + 1])]
        table = sorted(set(delta))
        data = [
            40,
            b + 1 - a,
            len(table),
            2**60 - 1,
            *path[a],
            *path[b],
            *(d for item in table for d in item),
        ]
        buf += (" ".join(map(str, data)) + "\n").encode()
        buf += bytes(table.index(edge) for edge in delta)
        where.extend((j, i) for i in range(1, b - a + 1))
    return buf, where


class Visits(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if engine is not None:
            cls.engine = engine
            return
        work = tempfile.TemporaryDirectory()
        cls.addClassCleanup(work.cleanup)
        cls.engine = Path(work.name) / "visits"
        subprocess.run(
            ["c++", "-std=c++17", "-O2", Path(__file__).with_name("visits.cpp"), "-o", cls.engine],
            check=True,
        )

    def compare(self, path, breaks):
        wire, where = encode(path, breaks)
        counts = collections.Counter(path)
        freq = {str(k): n for k, n in collections.Counter(counts.values()).items()}
        last = {p: i for i, p in enumerate(path)}
        before = [i for i, p in enumerate(path) if last[p] != i]
        # Chronological loop erasure, implemented independently of the last-visit skip.
        stack = []
        saved = set()
        for point in path:
            if point not in saved:
                saved.add(point)
                stack.append(point)
            else:
                while stack[-1] != point:
                    saved.remove(stack.pop())
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp) / "witness"
            run = subprocess.run([self.engine, output], input=wire, capture_output=True)
            self.assertEqual(run.returncode, 0, run.stderr)
            x = json.loads(run.stdout)
            self.assertEqual(x["multiplicities"], freq)
            self.assertEqual(x["points"], len(path))
            self.assertEqual(x["unique"], len(counts))
            self.assertEqual(x["loop_free"], len(stack))
            self.assertEqual(x["extra"], len(before))
            with output.open() as f:
                rd = list(csv.DictReader(f))
        self.assertEqual([int(d["first"]) for d in rd], before)
        cuts = {}
        for rec, i in zip(rd, before):
            j = last[path[i]]
            data = [int(z) for z in rec.values()]
            self.assertEqual(data[:-1], [i, j, *path[i], *where[i], *where[j]])
            if data[-1]:
                cuts[i] = j
        result = []
        pos = 0
        while pos < len(path):
            result.append(path[pos])
            pos = cuts.pop(pos, pos) + 1
        self.assertEqual(cuts, {})
        self.assertEqual(result, stack)

    def test_tiny(self):
        for pattern in (
            "AB",
            "ABCBA",
            "ABABCAC",
            "ABACAD",
            "ABCDCDBDCAB",
            "ABACBCDCDBDBCA",
            "ABCDCDCBA",
            "ABACABCABCA",
        ):
            seq = [(ord(x) - 64, 1) for x in pattern]
            self.compare(seq, [])
            self.compare(seq, list(range(1, len(seq) - 1)))

    def test_joins(self):
        # Equal coordinates on either side of a block and several seams.
        p = [(x, 1) for x in range(1, 4210)]
        p += p[-2:3921:-1]
        p += p[3923:4150]
        p += p[4148:0:-1]
        self.compare(p, [511, 512, 513, 4094, 4095, 4096, 4150, 4210])

    def test_general(self):
        rng = random.Random(184503)
        seq = [(1, 1)]
        for _ in range(2200):
            x, y = seq[-1]
            seq.extend([(x + 2, y), (x + 2, y + 2)])
        for _ in range(12000):
            u, v = rng.choice(
                [(1, 1), (1, -1), (-1, 1), (-1, -1), (0, 2), (0, -2), (2, 0), (-2, 0)]
            )
            a, b = seq[-1]
            seq.append(tuple(sorted((a + u, b + v), reverse=True)))
        self.compare(seq, sorted(rng.sample(range(1, len(seq) - 1), 60)))
        rev = seq[-2::-1]
        self.compare(seq + rev, [2100, len(seq) - 1, len(seq) + 511])

    def test_corrupt(self):
        wire, _ = encode([(1, 1), (3, 1), (3, 3), (4, 2)], [2])
        for broken in [
            wire[:-1],
            wire + b"\1",
            wire[:-1] + b"\xff",
            wire.replace(b"40 2 4\n", b"40 2 5\n"),
            wire.replace(b"40 2 4\n", b"40 3 4\n"),
            b"40 0 0\n",
        ]:
            r = subprocess.run([self.engine], input=broken, capture_output=True)
            self.assertNotEqual(r.returncode, 0)


class CutTable(unittest.TestCase):
    # a b c . . . a b c . . . d . d .     Two cuts. Three equivalent first cuts.
    header = "first,last,x,y,first_piece,first_index,last_piece,last_index,cut\n"
    rows = ["0,6,1,1,0,0,1,2,1", "1,7,3,1,0,1,1,3,0", "2,8,3,3,0,2,1,4,0", "12,14,9,5,2,2,3,1,1"]

    def check(self, rows, **overrides):
        report = dict(points=16, extra=4, lost=8, cuts=2)
        report.update(overrides)
        with tempfile.TemporaryDirectory() as root:
            file = Path(root) / "pairs.csv"
            file.write_text(self.header + "\n".join(rows) + "\n", encoding="ascii")
            visits.cuts(file, report)
            with file.with_suffix(".cuts.csv").open(encoding="ascii") as f:
                return report, list(csv.DictReader(f))

    def test_same_order(self):
        report, rows = self.check(self.rows)
        self.assertEqual(report["common_positions"], 3)
        self.assertEqual(report["longest_cut"], [0, 6])
        self.assertEqual([d["common_positions"] for d in rows], ["3", "1"])
        # The same three points revisited in a different order.
        shuffled = [self.rows[0], "1,8,3,1,0,1,1,4,0", "2,7,3,3,0,2,1,3,0", self.rows[3]]
        self.assertEqual(self.check(shuffled)[0]["common_positions"], 1)

    def test_inconsistent_table(self):
        for bad in [
            self.rows[:-1],
            [self.rows[0], self.rows[2], self.rows[1], self.rows[3]],
            [*self.rows[:3], "12,16,9,5,2,2,3,1,1"],
            [*self.rows[:3], "12,14,9,5,2,2,3,1,0"],
        ]:
            with self.assertRaises(ValueError):
                self.check(bad)
        for field in ("cuts", "extra", "lost"):
            with self.assertRaises(ValueError):
                self.check(self.rows, **{field: 0})


if __name__ == "__main__":
    if len(sys.argv) > 1 and not sys.argv[1].startswith("-"):
        engine = Path(sys.argv.pop(1)).resolve()
    unittest.main()
