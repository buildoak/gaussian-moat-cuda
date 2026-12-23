"""Generate small independent K32 fixtures and attack the supplementary check.

Usage: python3 test_check.py /path/to/source32_check
All data is generated in temporary storage. Ordinary samples carry the
fields needed by this checker. The campaign manifest has its own tests.
"""

import copy
import json
import math
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


JUMPS = [(x, y) for x in range(-5, 6) for y in range(-5, 6)
          if 0 < x * x + y * y <= 32]
INNER_END = 101**2 + 32 + math.isqrt(128 * 101**2)


def norm(p):
    return p[0] ** 2 + p[1] ** 2


def shell(radius):
    limit = radius**2
    prime = bytearray(b"\1") * (limit + 1)
    prime[:2] = b"\0\0"
    for p in range(2, radius + 1):
        if prime[p]:
            prime[p*p::p] = bytes(1 + (limit - p*p) // p)
    points = {(0, b) for b in range(103, radius + 1, 4) if prime[b]}
    for a in range(1, math.isqrt(limit // 2) + 1):
        for b in range(a, math.isqrt(limit - a*a) + 1):
            if a*a + b*b >= 101**2 and prime[a*a + b*b]:
                points.add((a, b))
    return points


def components(points, key):
    """Start each flood at its first point in the specified order."""
    unseen = set(points)
    for start in sorted(unseen, key=key):
        if start not in unseen:
            continue
        unseen.remove(start)
        found = [start]
        for x, y in found:
            for dx, dy in JUMPS:
                p = x + dx, y + dy
                if p in unseen:
                    unseen.remove(p)
                    found.append(p)
        yield found


def tile(points, i, j, outside):
    x, y = 256*i, 256*j
    halo = {p for p in points if -5 <= p[0]-x <= 261 and -5 <= p[1]-y <= 261}
    owned = {p for p in halo if 0 <= p[0]-x < 256 and 0 <= p[1]-y < 256}
    inner = {p for p in halo if norm(p) <= INNER_END}
    outer = {p for p in halo if norm(p) >= outside}
    faces = [{p for p in halo if abs(p[axis] - edge) <= 5}
             for axis, edge in [(1, y), (1, y+256), (0, x), (0, x+256)]]
    visible = inner.union(outer, *faces)
    weight = dict(i=i, j=j, owned=len(owned), inner=len(inner & owned),
                  bad=0, reserved=0, count=[0]*128, max_key=[0]*128)
    op = dict(inner_flags=[0]*16, outer_flags=[0]*16, tile_flags=0 if halo else 2,
              n=[], face_groups=[])
    labels = {}
    groups = [set(g) for g in components(halo, lambda p: p[::-1])
              if not visible.isdisjoint(g)]
    for index, group in enumerate(groups):
        labels.update(dict.fromkeys(group, index+1))
        for field, region in [("inner_flags", inner), ("outer_flags", outer)]:
            if region & group:
                op[field][index//8] |= 1 << (index % 8)
        own = group & owned
        weight["count"][index] = len(own)
        weight["max_key"][index] = max(
            (norm((a, b))*65536 + (a-x)*256 + b-y for a, b in own), default=0)
    for face_number, strip in enumerate(faces):
        order = tuple if face_number < 2 else lambda p: p[::-1]
        ports = list(components(strip, order))
        op["n"].append(len(ports))
        op["face_groups"].extend(labels[port[0]] for port in ports)
    op["face_groups"].extend([0]*(192 - len(op["face_groups"])))
    return weight, op


def fixture(radius):
    points = shell(radius)
    outside = radius**2 + 32 - math.isqrt(128 * radius**2)
    source_groups = [g for g in components(points, tuple)
                     if any(norm(p) <= INNER_END for p in g)]
    maximum, a, b = max((norm(p), *p) for g in source_groups for p in g)
    census = dict(schema="source32-v1", status="DIAGNOSTIC_NON_CLAIM",
                  k_sq=32, r_inner=101, r_outer=radius,
                  prefix=dict(strict_inner=634, collar=59, reached=693),
                  timings_seconds=dict(device=0, reducer=0, prefix=0), samples=[])
    rows = []
    for i in range(radius//256 + 1):
        for j in range(radius//256 + 1):
            if j+1 < i or (i*256)**2 + (max(i, j)*256)**2 > radius**2:
                continue
            weight, op = tile(points, i, j, outside)
            census["samples"].append(weight)
            rows.append(dict(schema_version=2, k_sq=32, r_inner=101, r_outer=radius,
                             width=radius-101, claim_id=f"k32-r101-w{radius-101}",
                             region="full-octant", telemetry_level="audit",
                             tile=dict(i=i, j=j, a_lo=256*i, b_lo=256*j),
                             tileop=op))
    census["summary"] = dict(
        tiles=len(rows), shell_primes=len(points), inner_primes=59,
        source_components=len(source_groups), source_primes=sum(map(len, source_groups)),
        max_norm_sq=maximum, a=a, b=b, meets_outer=maximum >= outside)
    return census, rows


class CheckerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.small = fixture(478)

    def check(self, census, rows, expected=None, radius=None):
        with tempfile.TemporaryDirectory() as temp:
            c = Path(temp, "census.json")
            r = Path(temp, "samples.jsonl")
            c.write_text(census if isinstance(census, str) else json.dumps(census))
            r.write_text("".join(json.dumps(row) + "\n" for row in rows))
            result = subprocess.run(
                [CHECKER, "--outer", str(radius or census["r_outer"]),
                 "--samples", r, "--census", c], capture_output=True, text=True)
            if expected is not None:
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn(expected, result.stderr)
            else:
                self.assertEqual(result.returncode, 0, result.stderr)
                audit = json.loads(result.stdout)
                self.assertEqual(audit["status"], "DIAGNOSTIC_NON_CLAIM")
                self.assertIs(audit["direct_shell_check"], True)
                self.assertEqual(audit["checked_samples"], len(rows))
                self.assertEqual(audit["reported_summary"], census["summary"])

    def test_small(self):
        census, rows = self.small
        self.assertEqual(census["summary"]["source_primes"], 9545)
        self.assertEqual(len(rows), 4)
        self.check(census, rows)

    def test_interiors(self):
        census, rows = fixture(2048)
        self.assertEqual(census["summary"]["shell_primes"], 147462)
        self.assertEqual(census["summary"]["source_primes"], 147453)
        self.assertEqual(sum(t["owned"] - sum(t["count"]) for t in census["samples"]), 6)
        self.check(census, rows)
        census["summary"]["source_primes"] += 1
        self.check(census, rows, "source_primes")

    def test_mark_without_a_port(self):
        census, rows = fixture(1300)
        self.check(census, rows)
        for weights, row in zip(census["samples"], rows):
            wire = row["tileop"]
            for k, size in enumerate(weights["count"]):
                if (size and k+1 not in wire["face_groups"]
                        and wire["outer_flags"][k//8] & (1 << (k % 8))):
                    weights["count"][k] = weights["max_key"][k] = 0
                    self.check(census, rows, f"count[{k}]")
                    return
        self.fail("missing marked component with no port")

    def test_corruption(self):
        for path, value, reason in [
            (["status"], "SOURCE_DEAD_CERT", "claim status"),
            (["prefix", "reached"], 692, "reached"),
            (["timings_seconds", "device"], -1.0, "invalid time"),
            (["summary", "tiles"], 3, "tiles"),
            (["summary", "source_components"], 2, "source_components"),
            (["summary", "source_primes"], True, "unsigned"),
            (["summary", "max_norm_sq"], 228468, "max_norm_sq"),
            (["summary", "meets_outer"], 1, "outer contact"),
            (["summary", "a"], 2**64 - 1, "outside"),
            (["samples", 0, "bad"], 1, "bad"),
            (["samples", 0, "reserved"], 2**64, "unsigned"),
            (["samples", 0, "inner"], 59.0, "unsigned"),
            (["samples", 0, "count", 127], 65536, "count[127]"),
            (["samples", 0, "max_key", 0], 0, "max_key[0]"),
            (["samples", 0, "count"], [0]*127, "length"),
            (["samples", 0, "i"], 2**64 - 1, "inactive"),
        ]:
            with self.subTest(path=path):
                census, rows = copy.deepcopy(self.small)
                obj = census
                for key in path[:-1]:
                    obj = obj[key]
                obj[path[-1]] = value
                self.check(census, rows, reason)

    def test_binding(self):
        census, rows = copy.deepcopy(self.small)
        self.check(census, rows, "r_outer", radius=2048)
        self.check(census, rows[:-1], "missing")
        self.check(census, rows + [rows[-1]], "extra ordinary")
        self.check(census, rows[::-1], "sample 0")
        self.check(census, rows, "control radius", radius=2**64)
        self.check('{"schema":0,' + json.dumps(census)[1:], rows, "duplicate key", radius=478)
        rows[0]["tileop"]["face_groups"][0] += 256
        self.check(census, rows, "face_groups")
        census["samples"][1] = census["samples"][0]
        rows[0], rows[1] = self.small[1][0], self.small[1][0]
        self.check(census, rows, "duplicate tile")


if __name__ == "__main__":
    CHECKER = str(Path(sys.argv.pop(1)).resolve())
    unittest.main()
