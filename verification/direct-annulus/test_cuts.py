# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Replay tiny cuts against a flood fill. Try a piece where the shortcut is wrong."""
from copy import deepcopy
from io import BytesIO
import lzma
from math import isqrt
from pathlib import Path
import subprocess
import tarfile
import tempfile
import unittest

from cuts import bundle, compare, native, strips, unpack
from receipts import single_run, verify_execution
from records import Case, HERE, SHARED, build, compile_one, digest, member, parse


def direct(case, count):
    # Build the enlarged graph directly. Test all 128 possible displacements.
    n = case.inner**2
    points = {(x, y) for x in range(case.stop) for y in range(
        max(x, isqrt(n-x*x-1)+1), isqrt(case.outer**2-x*x)+1) if member(case, x, y)}
    jumps = [(x, y) for x in range(-6, 7) for y in range(-6, 7) if 0 < x*x+y*y <= case.k]
    boundaries = [case.interval(i, count)[0] for i in range(1, count)]
    touches = [{p for p in points if b-6 <= p[0] < b+6} for b in boundaries]
    def best(row):
        return list(min(row, key=lambda p: (-sum(t*t for t in p), p))) if row else None

    def walk(across):
        farthest = [[] for _ in touches]
        remaining = points.copy()
        components = 0
        while remaining:
            components += 1
            queue = [remaining.pop()]
            for x, y in queue:
                for a, b in jumps:
                    q = x+a, y+b
                    if q in remaining and (across or not any(
                            min(x, x+a) < cut <= max(x, x+a) for cut in boundaries)):
                        remaining.remove(q)
                        queue.append(q)
            if min(x*x+y*y for x, y in queue) <= n+case.k+isqrt(4*case.k*n):
                for i, strip in enumerate(touches):
                    if not strip.isdisjoint(queue):
                        farthest[i].extend(queue)
        return components, list(map(best, farthest))

    return walk(False), walk(True), [len(z) for z in touches]


class Cuts(unittest.TestCase):
    k = 40

    @classmethod
    def setUpClass(cls):
        temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temp.cleanup)
        cls.work = Path(temp.name)
        cls.binary = build(cls.work, cls.k)
        cls.geometry = compile_one(HERE/"geometry.cpp", cls.work/"geometry")
        cls.case = Case(cls.k, 20000, 20013)
        cls.folder, cls.data, cls.index, cls.raw = cls.make(cls.case, 4)

    @classmethod
    def make(cls, case, count):
        folder = cls.work/str(case.inner)
        folder.mkdir()
        cmd = [str(cls.binary), *case.args(), "--slab", "64", "--jobs", "1"]
        pieces = []
        for i in range(count):
            key = f"{i:03d}"
            path = folder/f"{key}.seam"
            args = [*cmd, "--chunks", str(count), "--chunk", str(i), "--save", str(path)]
            run = subprocess.run(args, check=True, capture_output=True)
            (folder/f"{key}.log").write_bytes(run.stderr)
            stats = single_run(run.stdout, run.stderr, {"machine": "demo", "jobs": 1, "slab": 64},
                               SHARED)
            pieces.append(dict(index=i, receipt_sha256=digest(path.read_bytes()),
                               record=parse(run.stdout), run=stats))
        # A separate whole scan supplies the edge, component and reach totals.
        raw = subprocess.check_output(cmd, stderr=subprocess.DEVNULL)
        merged = parse(raw)
        index = dict(schema="direct-annulus-execution-v1", case="demo", mode="chunks",
                     pieces=pieces, record_sha256=digest(raw),
                     seam_edges=merged["edges"]-sum(p["record"]["edges"] for p in pieces),
                     seam_unions=sum(p["record"]["components"] for p in pieces)-merged["components"])
        verify_execution("demo", case, raw, index, cls.geometry)
        return folder, bundle(folder, count), index, raw

    def read(self, data, index=None):
        return unpack(data, self.case, (index or self.index)["pieces"])

    def test_both_replays(self):
        self.assertEqual(self.data, bundle(self.folder, 4))
        with tarfile.open(fileobj=BytesIO(self.data), mode="r:xz") as tar:
            self.assertEqual(tar.getnames(),
                             [f"{i:03d}.{ext}" for i in range(4) for ext in ("seam", "log")])
            for obj in tar:
                self.assertTrue(obj.isreg())
                self.assertEqual(tar.extractfile(obj).read(), (self.folder/obj.name).read_bytes())
        receipts = self.read(self.data)
        native(self.binary, self.case, receipts, self.raw, self.work)
        cuts = strips(self.case, self.index["pieces"], receipts)
        merged = parse(self.raw)
        top = compare(cuts, self.index, merged)
        (before, prior), (components, tips), sites = direct(self.case, 4)
        self.assertEqual(components, merged["components"])
        self.assertEqual(before-components, self.index["seam_unions"])
        self.assertEqual(sites, [sum(c["contact_sites"]) for c in cuts])
        self.assertEqual(prior, [c["prior"] for c in cuts])
        self.assertEqual(tips, [c["max_reached_at_seam"] for c in cuts])
        self.assertIsNotNone(top)
        with self.assertRaises(ValueError):
            compare(cuts[1:], self.index, merged)
        for field in ("seam_edges", "seam_unions"):
            changed = deepcopy(cuts)
            changed[0][field] += 1
            with self.assertRaisesRegex(ValueError, field):
                compare(changed, self.index, merged)
        with self.assertRaisesRegex(ValueError, "maximum"):
            compare(cuts, self.index, dict(merged, farthest=None))

    def test_two_cuts_share_a_group(self):
        case = Case(self.k, 1, 90)
        _, data, index, _ = self.make(case, 8)
        receipts = unpack(data, case, index["pieces"])
        with self.assertRaisesRegex(ValueError, "spans both strips"):
            strips(case, index["pieces"], receipts)

    def test_manifest_mismatch(self):
        for field in ("receipt_sha256", "log_sha256", "timing", "index"):
            m = deepcopy(self.index)
            p = m["pieces"][1]
            if field == "timing":
                p["run"]["resources"]["elapsed_s"] += 1
            elif field == "index":
                p["index"] = 0
            elif field == "log_sha256":
                p["run"][field] = "a"*64
            else:
                p[field] = "b"*64
            with self.subTest(field=field), self.assertRaises(ValueError):
                self.read(self.data, m)

    def test_archive_rejections(self):
        raw = lzma.decompress(self.data)
        for name in ("../x", "000.log", "001.seam"):
            h = tarfile.TarInfo(name)
            h.size = len((self.folder/"000.seam").read_bytes())
            with self.subTest(name=name), self.assertRaises(ValueError):
                self.read(lzma.compress(h.tobuf(tarfile.USTAR_FORMAT)+raw[512:]))
        h = tarfile.TarInfo("000.seam")
        h.type = tarfile.SYMTYPE
        h.linkname = "../elsewhere"
        with self.assertRaises(ValueError):
            self.read(lzma.compress(h.tobuf(tarfile.USTAR_FORMAT)+raw[512:]))
        with self.assertRaises(ValueError):
            self.read(self.data+self.data)
        for data in (raw[:-512], raw+b"\0"*512, raw[:-1]+b"x",
                     raw[:512]+bytes([raw[512]^128])+raw[513:]):
            with self.assertRaises(ValueError):
                self.read(lzma.compress(data))


class Cuts36(Cuts):
    k = 36


if __name__ == "__main__":
    unittest.main()
