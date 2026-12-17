"""A small, completely enumerable graph with the actual J/L/H endings."""
from pathlib import Path
import subprocess
import tempfile
import unittest

from except_two import J, L, H, INDEX, MAXIMUM, SKIP, bound, norm, reconstruction
from one_edge import build_variant
from records import Case, build, parse
from test_last_slice import population


class ExceptTwo(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.root = Path(tmp.name)
        plain, other = cls.root/"ordinary", cls.root/"other"
        plain.mkdir()
        other.mkdir()
        cls.normal = build(plain, 40)
        cls.mask, cls.tag = build_variant(other, True, SKIP)

    def test_full_population(self):
        case = Case(40, 855207900, 855208016)
        first, end = J[0]-54, J[0]+55
        points = population(case, first, end)
        near = {p for p in points if (norm(p)-case.inner**2-40)**2 <= 160*case.inner**2}
        queue = list(near)
        for x, y in queue:
            for p in points-near:
                if (x-p[0])**2+(y-p[1])**2 <= 40:
                    queue.append(p)
                    near.add(p)
        self.assertEqual((len(points), len(near)), (392, 278))
        self.assertEqual(sorted(near, key=norm, reverse=True)[:3], [J, L, H])
        args = [*case.args(), "--x-begin", str(first), "--x-end", str(end)]
        for slab in (6, 64, end-first):
            rows = []
            for binary in (self.normal, self.mask):
                data = subprocess.check_output([binary, *args, "--slab", str(slab)],
                                               stderr=subprocess.DEVNULL)
                rows.append(parse(data))
            self.assertEqual(rows[0]["vertices"], len(points))
            self.assertEqual(rows[0]["farthest"], list(J))
            self.assertEqual(rows[1], {**rows[0], MAXIMUM: norm(H), "farthest": list(H)})

    def contacts(self, radius):
        case = Case(40, 855207900, 855208016)
        first, end = J[0]-radius, J[0]+radius
        blobs = []
        for binary in (self.normal, self.mask):
            path = binary.parent/f"test-{radius}.seam"
            data = subprocess.check_output([binary, *case.args(), "--x-begin", str(first),
                                            "--x-end", str(end), "--save", path, "--slab", "64"],
                                           stderr=subprocess.DEVNULL)
            blobs.append((parse(data), path.read_bytes()))
        return blobs

    def test_exposed_component(self):
        # The routes to J and H now touch a cut. Updating only the summary
        # is wrong here and must not reproduce the new contact packet.
        (a, raw), (b, changed) = self.contacts(128)
        self.assertEqual(a["farthest"], list(J))
        self.assertEqual(b["farthest"], list(H))
        self.assertNotEqual(reconstruction(raw, self.tag, H), changed)

    def test_contact_reconstruction(self):
        (a, raw), (b, changed) = self.contacts(256)
        self.assertEqual(a, b)
        self.assertEqual(reconstruction(raw, self.tag, b["farthest"]), changed)
        self.assertNotEqual(reconstruction(raw, self.tag, J), changed)

    def test_other_seams_and_other_pieces_matter(self):
        pieces = [{"record": {MAXIMUM: 1}} for _ in range(64)]
        pieces[INDEX]["record"] = {MAXIMUM: norm(J), "farthest": J}
        masked = {MAXIMUM: norm(H), "farthest": H}
        self.assertEqual(bound(pieces, masked, [0, 1]), norm(H))
        for bad in (J, H, None):
            with self.assertRaisesRegex(ValueError, "a cut"):
                bound(pieces, masked, bad)
        pieces[-1]["record"][MAXIMUM] = norm(L)
        with self.assertRaisesRegex(ValueError, "piece 63"):
            bound(pieces, masked, [0, 1])


if __name__ == "__main__":
    unittest.main()
