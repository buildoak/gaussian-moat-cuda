# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Try both edits on small graphs which include the three actual endpoints."""
from math import isqrt
from pathlib import Path
import subprocess
import tempfile
import unittest

from one_edge import A, P, T, TIPS, U, build_variant, modified
from edge_replay import (D, check_scope, compare_maxima, difference, ignore_ends, local_check, norm,
                         sealed_contact, width)
from records import (Case, HERE, MAXIMUM, SHARED, build, check_record, compile_one, digest,
                     member, parse)


def population(case, first, last):
    return {(x, y) for x in range(first, last)
            for y in range(isqrt(case.inner**2-x*x-1)+1, isqrt(case.outer**2-x*x)+1)
            if member(case, x, y)}


def census(points, case, experiment):
    """Flood fill after testing every unordered pair, without strips or a union-find."""
    neighbours = {p: [] for p in points}
    count = 0
    for p in points:
        for q in points:
            if p >= q or (experiment == "edge" and p == P and q == A):
                continue
            if (p[0]-q[0])**2+(p[1]-q[1])**2 <= 40:
                neighbours[p].append(q)
                neighbours[q].append(p)
                count += 1
    marks = {p for p in points if norm(p) <= case.inner**2 + 40 + isqrt(160*case.inner**2)}
    remaining = points.copy()
    reached = set()
    groups = 0
    while remaining:
        groups += 1
        queue = [remaining.pop()]
        for p in queue:
            for q in neighbours[p]:
                if q in remaining:
                    queue.append(q)
                    remaining.remove(q)
        if not marks.isdisjoint(queue):
            reached.update(queue)
    if experiment == "other":
        reached.difference_update(TIPS)
    farthest = max(sorted(reached), key=norm)
    return {"vertices": len(points), "edges": count, "components": groups,
            "inner_sites": len(marks), "farthest": list(farthest), MAXIMUM: norm(farthest)}


class LastSlice(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scratch = tempfile.TemporaryDirectory()
        cls.addClassCleanup(cls.scratch.cleanup)
        cls.work = Path(cls.scratch.name)
        cls.geo = compile_one(HERE/"geometry.cpp", cls.work/"geometry")
        cls.binaries = {}
        for name in ("normal", "edge", "other"):
            d = cls.work/name
            d.mkdir()
            if name == "normal":
                cls.binaries[name] = build(d, 40), SHARED
            else:
                cls.binaries[name] = build_variant(d, name == "other")

    def native(self, name, case, first, end, slab):
        binary, tag = self.binaries[name]
        cut = self.work/f"{name}-{case.inner}-{slab}.seam"
        args = [str(binary), *case.args(), "--x-begin", str(first), "--x-end", str(end)]
        out = subprocess.check_output([*args, "--slab", str(slab), "--jobs", "2",
                                       "--save", str(cut)], stderr=subprocess.DEVNULL)
        data = cut.read_bytes()
        self.assertEqual(data[:72], b"GMSEAM01"+tag.encode())
        self.assertEqual(digest(data[:-32]), data[-32:].hex())
        self.assertEqual(subprocess.check_output([*args, "--merge", str(cut)],
                                                 stderr=subprocess.DEVNULL), out)
        for wrong, _ in self.binaries.values():
            if binary == wrong:
                continue
            check = subprocess.run([str(wrong), *args[1:], "--merge", str(cut)],
                                   capture_output=True, text=True)
            self.assertNotEqual(check.returncode, 0)
            self.assertIn("source", check.stderr)
        r = parse(out)
        check_record(r, case, self.geo, (first, end))
        return r

    def exercise(self, inner):
        case = Case(40, inner, 855184860)
        first, end = T[0]-65, T[0]+66
        points = population(case, first, end)
        self.assertLessEqual({A, P, *TIPS}, points)
        runs = {}
        for name in self.binaries:
            control = census(points, case, name)
            # P-A crosses a slab boundary for width 6 and is internal for width 131.
            for slab in (6, 64, 131):
                row = self.native(name, case, first, end, slab)
                self.assertEqual({k: row[k] for k in control}, control)
                self.assertEqual(row, runs.setdefault(name, row))
        difference(runs["normal"], runs["edge"])
        a, b = runs["normal"], runs["other"]
        ignore_ends(a, b)
        if a["farthest"] == list(T):
            compare_maxima(a, runs["edge"], b)
            with self.assertRaises(ValueError):
                difference(a, dict(runs["edge"], components=a["components"]))
            with self.assertRaises(ValueError):
                compare_maxima(a, dict(runs["edge"], farthest=list(T)), b)
            with self.assertRaises(ValueError):
                ignore_ends(a, dict(b, edges=b["edges"]+1))
        self.assertEqual({k for k in a if a[k] != b[k]}, {MAXIMUM, "farthest"}
                         if a["farthest"] == list(T) else set())
        return [row["farthest"] for row in runs.values()]

    def test_different_ends(self):
        fourth = T[0]+48, T[1]-50
        self.assertEqual(self.exercise(855184771), list(map(list, [T, U, fourth])))
        self.assertEqual([width(norm(z)) for z in (*TIPS, fourth)], [184847]*3+[184845])

    def test_same_end(self):
        self.assertEqual(self.exercise(855184802), [[T[0]-24, T[1]+48]]*3)

    def test_a_limit_on_the_last_piece_does_not_cover_the_whole_octant(self):
        tip = [98423873, 849525442]
        prefix = {"farthest": tip, MAXIMUM: norm(tip)}
        row = {"totals": dict(prefix),
               "join": {"max_reached_at_seam": [595315251, 613722890]}}
        check_scope(prefix, [row]*3)
        with self.assertRaisesRegex(ValueError, "unrestricted maximum"):
            check_scope(prefix, [row, dict(row, totals={"farthest": list(T), MAXIMUM: norm(T)})])
        for point in (T, D, None):
            with self.assertRaisesRegex(ValueError, "reaching the cut"):
                check_scope(prefix, [row, dict(row, join={"max_reached_at_seam": point})])
        with self.assertRaisesRegex(ValueError, "beat the last piece"):
            check_scope({"farthest": list(T), MAXIMUM: norm(T)}, [row])

    def test_sealed(self):
        local_check()
        contact = {"record_sha256": "a"*64, "groups": [[595312289, 613700610, False]],
                   "ids": [[0]]}
        other = dict(contact, record_sha256="b"*64)
        sealed_contact(contact, other)
        with self.assertRaises(ValueError):
            sealed_contact(contact, dict(other, groups=[[595312289, 613700610, True]]))
        with self.assertRaises(ValueError):
            sealed_contact(contact, dict(other, groups=[[595312290, 613700610, False]]))
        with self.assertRaises(ValueError):
            exposed = dict(other, groups=[[*T, True]])
            sealed_contact(exposed, exposed)

    def test_only_the_intended_edits(self):
        legacy = (HERE/"direct.cpp").read_text()
        for other in (True, False):
            sources, identity = modified(other)
            self.assertEqual(identity, self.binaries["other" if other else "edge"][1])
            lines = sources["direct.cpp"].decode().splitlines()
            self.assertEqual(sum(line not in lines for line in legacy.splitlines()), 1)
            for name, data in sources.items():
                if name != "direct.cpp":
                    self.assertEqual(data, (HERE/name).read_bytes())


if __name__ == "__main__":
    unittest.main()
