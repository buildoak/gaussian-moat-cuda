"""Generate independent K32 and K34 fixtures and attack the supplementary check.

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


def inner_end(k_sq):
    return 101**2 + k_sq + math.isqrt(4 * k_sq * 101**2)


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


def components(points, key, k_sq):
    """Start each flood at its first point in the specified order."""
    jumps = [(x, y) for x in range(-5, 6) for y in range(-5, 6)
             if 0 < x * x + y * y <= k_sq]
    unseen = set(points)
    for start in sorted(unseen, key=key):
        if start not in unseen:
            continue
        unseen.remove(start)
        found = [start]
        for x, y in found:
            for dx, dy in jumps:
                p = x + dx, y + dy
                if p in unseen:
                    unseen.remove(p)
                    found.append(p)
        yield found


def tile(points, i, j, outside, k_sq):
    x, y = 256*i, 256*j
    halo = {p for p in points if -5 <= p[0]-x <= 261 and -5 <= p[1]-y <= 261}
    owned = {p for p in halo if 0 <= p[0]-x < 256 and 0 <= p[1]-y < 256}
    inner = {p for p in halo if norm(p) <= inner_end(k_sq)}
    outer = {p for p in halo if norm(p) >= outside}
    faces = [{p for p in halo if abs(p[axis] - edge) <= 5}
             for axis, edge in [(1, y), (1, y+256), (0, x), (0, x+256)]]
    visible = inner.union(outer, *faces)
    weight = dict(i=i, j=j, owned=len(owned), inner=len(inner & owned),
                  bad=0, reserved=0, count=[0]*128, max_key=[0]*128)
    op = dict(inner_flags=[0]*16, outer_flags=[0]*16, tile_flags=0 if halo else 2,
              n=[], face_groups=[])
    labels = {}
    groups = [set(g) for g in components(halo, lambda p: p[::-1], k_sq)
              if not visible.isdisjoint(g)]
    for index, group in enumerate(groups):
        labels.update(dict.fromkeys(group, index+1))
        for field, region in [("inner_flags", inner), ("outer_flags", outer)]:
            if region & group:
                op[field][index//8] |= 1 << (index % 8)
        own = group & owned
        weight["count"][index] = len(own)
        if own:
            a, b = max(own, key=lambda p: (norm(p), p))
            n = norm((a, b))
            weight["max_key"][index] = (n if k_sq == 32 else n//4)*65536 + (a-x)*256 + b-y
    for face_number, strip in enumerate(faces):
        order = tuple if face_number < 2 else lambda p: p[::-1]
        ports = list(components(strip, order, k_sq))
        op["n"].append(len(ports))
        op["face_groups"].extend(labels[port[0]] for port in ports)
    op["face_groups"].extend([0]*(192 - len(op["face_groups"])))
    return weight, op


def sample(points, i, j, radius, k_sq):
    outside = radius**2 + k_sq - math.isqrt(4 * k_sq * radius**2)
    weight, op = tile(points, i, j, outside, k_sq)
    row = dict(schema_version=2, k_sq=k_sq, r_inner=101, r_outer=radius,
               width=radius-101, claim_id=f"k{k_sq}-r101-w{radius-101}",
               region="full-octant", telemetry_level="audit",
               tile=dict(i=i, j=j, a_lo=256*i, b_lo=256*j), tileop=op)
    return weight, row


def fixture(radius, k_sq=32):
    points = shell(radius)
    outside = radius**2 + k_sq - math.isqrt(4 * k_sq * radius**2)
    seeds = {p for p in points if norm(p) <= inner_end(k_sq)}
    source_groups = [g for g in components(points, tuple, k_sq) if not seeds.isdisjoint(g)]
    maximum, a, b = max((norm(p), *p) for g in source_groups for p in g)
    census = dict(schema=f"source{k_sq}-v1", status="DIAGNOSTIC_NON_CLAIM",
                  k_sq=k_sq, r_inner=101, r_outer=radius,
                  prefix=dict(strict_inner=634, collar=len(seeds), reached=634+len(seeds)),
                  timings_seconds=dict(device=0, reducer=0, prefix=0), samples=[])
    rows = []
    for i in range(radius//256 + 1):
        for j in range(radius//256 + 1):
            if j+1 < i or (i*256)**2 + (max(i, j)*256)**2 > radius**2:
                continue
            weight, row = sample(points, i, j, radius, k_sq)
            census["samples"].append(weight)
            rows.append(row)
    census["summary"] = dict(
        tiles=len(rows), shell_primes=len(points), inner_primes=len(seeds),
        source_components=len(source_groups), source_primes=sum(map(len, source_groups)),
        max_norm_sq=maximum, a=a, b=b, meets_outer=maximum >= outside)
    return census, rows


def prime(n):
    """Twelve prime bases, independent of the checker's seven-base test."""
    if n < 2:
        return False
    d, s = n - 1, 0
    while not d % 2:
        d //= 2
        s += 1
    for b in (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37):
        if n % b == 0:
            return n == b
        v = pow(b, d, n)
        if v == 1 or v == n-1:
            continue
        for _ in range(s-1):
            v = v*v % n
            if v == n-1:
                break
        else:
            return False
    return True


def cap_points(i, j, radius):
    """These selected tiles are off-axis, above the diagonal, near the outer arc."""
    points = set()
    for x in range(256*i-5, 256*i+262):
        top = min(256*j+261, math.isqrt(radius**2 - x*x))
        for y in range(256*j-5, top+1):
            if prime(x*x + y*y):
                points.add((x, y))
    return points


def full_size_fixture():
    """Check the 64-bit keys without simulating a sweep of the disk.

    Use 512 real tiles but a made-up reachable population. This checker
    has no manifest or complete inventory and cannot tell the difference.
    """
    radius = 24289458
    a, b = 3587889, 24023000
    census = dict(schema="source34-v1", status="DIAGNOSTIC_NON_CLAIM",
                  k_sq=34, r_inner=101, r_outer=radius,
                  prefix=dict(strict_inner=634, collar=60, reached=694),
                  timings_seconds=dict(device=0, reducer=0, prefix=0), samples=[],
                  summary=dict(tiles=3535361206, shell_primes=8944826920097,
                               inner_primes=60, source_components=1, source_primes=10**12,
                               max_norm_sq=a*a+b*b, a=a, b=b, meets_outer=False))
    # Include the reported farthest point, its left neighbour and the seed
    # tile. For speed, choose the rest among tiles barely touching the disk.
    thin = []
    for i in range(32000, 67000):
        remaining = radius**2 - (256*i)**2
        j = math.isqrt(remaining)//256
        thin.append((remaining - (256*j)**2, i, j))
    tiles = [(a//256, b//256), (a//256-1, b//256), (0, 0)]
    tiles += [(i, j) for _, i, j in sorted(thin)[:509]]
    rows = []
    for i, j in tiles:
        if i == 0:
            points = shell(370)  # 261² + 261² < 370²
        else:
            points = cap_points(i, j, radius)
        weight, row = sample(points, i, j, radius, 34)
        census["samples"].append(weight)
        rows.append(row)
    return census, rows


class CheckerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.small = fixture(478)

    def check(self, census, rows, expected=None, radius=None, k_sq=None, direct=True):
        with tempfile.TemporaryDirectory() as temp:
            c = Path(temp, "census.json")
            r = Path(temp, "samples.jsonl")
            c.write_text(census if isinstance(census, str) else json.dumps(census))
            r.write_text("".join(json.dumps(row) + "\n" for row in rows))
            cmd = [CHECKER, "--outer", str(radius or census["r_outer"]),
                   "--samples", r, "--census", c]
            if k_sq is not None:
                cmd.extend(("--k-sq", str(k_sq)))
            result = subprocess.run(cmd, capture_output=True, text=True)
            if expected is not None:
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn(expected, result.stderr)
            else:
                self.assertEqual(result.returncode, 0, result.stderr)
                audit = json.loads(result.stdout)
                self.assertEqual(audit["status"], "DIAGNOSTIC_NON_CLAIM")
                self.assertIs(audit["direct_shell_check"], direct)
                self.assertIs(audit["prefix_checked"], True)
                self.assertEqual(audit["checked_samples"], len(rows))
                self.assertEqual(audit["reported_summary"], census["summary"])

    def test_small(self):
        census, rows = self.small
        self.assertEqual(census["summary"]["source_primes"], 9545)
        self.assertEqual(len(rows), 4)
        self.check(census, rows)
        self.check(census, rows, k_sq=32)

    def test_new_jump(self):
        points = shell(768)
        neighbours = {p for p in points if 0 < p[0]**2 + (p[1]-563)**2 <= 34}
        self.assertEqual(neighbours, {(3, 568)})
        census, rows = fixture(768, 34)
        self.assertEqual(census["summary"]["source_primes"], 23586)
        self.check(census, rows, k_sq=34)
        # A K32-only neighbour test would miss the step to (3,568).
        census["summary"].update(a=0, b=563, max_norm_sq=563**2, meets_outer=False)
        self.check(census, rows, "a farther prime", k_sq=34)

    def test_k34_interior(self):
        census, rows = fixture(1300, 34)
        self.assertEqual(census["summary"]["source_primes"], 63140)
        self.check(census, rows, k_sq=34)
        census["summary"]["source_primes"] += 1
        self.check(census, rows, "source_primes", k_sq=34)

    def test_k34_binding(self):
        census, rows = fixture(478, 34)
        self.check(census, rows, k_sq=34)
        self.check(census, rows, "unknown census schema")
        self.check(census, rows, "expected K", k_sq=36)
        self.check(census, rows, "control radius", radius=2823061, k_sq=34)
        self.check(census, rows, "control radius", radius=24289458, k_sq=32)
        for path, value, reason in [
            (["k_sq"], 32, "k_sq"),
            (["prefix", "collar"], 59, "collar"),
            (["prefix", "reached"], 693, "reached"),
            (["summary", "inner_primes"], 59, "inner_primes"),
            (["samples", 0, "max_key"], self.small[0]["samples"][0]["max_key"], "max_key["),
        ]:
            with self.subTest(path=path):
                bad = copy.deepcopy(census)
                node = bad
                for key in path[:-1]:
                    node = node[key]
                node[path[-1]] = value
                self.check(bad, rows, reason, k_sq=34)
        rows[0]["claim_id"] = "k32-r101-w377"
        self.check(census, rows, "wrong ordinary sample context", k_sq=34)

    def test_k34_large_keys(self):
        census, rows = full_size_fixture()
        self.check(census, rows, k_sq=34, direct=False)
        weights = census["samples"][0]
        slot, key = max(enumerate(weights["max_key"]), key=lambda item: item[1])
        self.assertGreaterEqual(key, 2**63)
        self.assertLess(key, 2**64)
        x = 256*weights["i"] + (key // 256) % 256
        y = 256*weights["j"] + key % 256
        self.assertEqual(4*(key//65536)+1, x*x + y*y)
        for wrong in (key - 2**63, key - 2**64, key ^ 1,
                      (norm((x, y))*65536 + key%65536) % 2**64):
            with self.subTest(key=wrong):
                weights["max_key"][slot] = wrong
                self.check(census, rows, f"max_key[{slot}]", k_sq=34)
        weights["max_key"][slot] = key
        census["summary"]["shell_primes"] += 1
        self.check(census, rows, "shell_primes", k_sq=34)

    def test_k34_join(self):
        radius = 24289458
        e = (3587889, 24023000)
        z = (e[0]-48, e[1]-54)
        i, j = e[0]//256, e[1]//256
        left = cap_points(i-1, j, radius)
        right = cap_points(i, j, radius)
        self.assertEqual((len(left), len(right), len(left & right)), (2515, 2134, 94))
        lw, left_row = sample(left, i-1, j, radius, 34)
        rw, right_row = sample(right, i, j, radius, 34)

        def face(row, index):
            op = row["tileop"]
            start = sum(op["n"][:index])
            return op["face_groups"][start:start+op["n"][index]]

        # Bitmaps assign local labels in increasing y, then x. Port
        # numbers are one-based. Five bridges, four distinct neighbours.
        l, r = face(left_row, 3), face(right_row, 2)
        self.assertEqual((len(l), len(r)), (17, 17))
        ports = [k for k, label in enumerate(l, 1) if label == 6]
        self.assertEqual(ports, [4, 5, 10, 11, 13])
        joined = [r[k-1] for k in ports]
        self.assertEqual(joined, [17, 17, 25, 29, 28])
        weights = [lw["count"][5]] + [rw["count"][k-1] for k in sorted(set(joined))]
        self.assertEqual(weights, [836, 249, 20, 180, 23])
        self.assertEqual(rw["max_key"][27], 9666190974588039640)
        # The pair eight units to the right survives solely on its outer mark.
        wire = right_row["tileop"]
        self.assertNotIn(43, wire["face_groups"])
        self.assertTrue(wire["outer_flags"][42//8] & (1 << (42 % 8)))
        self.assertEqual(rw["count"][42], 2)
        self.assertEqual(rw["max_key"][42], 9666191915132664280)

        def cluster(points):
            return next(g for g in components(points, tuple, 34) if e in g)

        self.assertNotIn(z, cluster(right))
        merged = cluster(left | right)
        self.assertIn(z, merged)
        owned = [(x, y) for x, y in merged if x//256 in (i-1, i) and y//256 == j]
        self.assertEqual((len(merged), len(owned)), (1317, 1308))
        self.assertEqual(sum(weights), len(owned))
        self.assertEqual(max(merged, key=norm), e)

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
