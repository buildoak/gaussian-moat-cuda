# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Break the two-crossing calculation one assertion at a time."""
from copy import deepcopy
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
import zlib

from change_farms import (CHAIN, CROSSINGS, EVIDENCE, HERE, RAW_HASH, STEP_FILE, TIPS,
                          checksums, contacts, coordinates, decode, decompress, digest,
                          fetch, links, lower, separate, trace)


class TwoCrossings(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        hashes = checksums(EVIDENCE/"SHA256SUMS")
        cls.sites, cls.groups = contacts(EVIDENCE, hashes)
        cls.graph = links(cls.sites)
        cls.member = fetch(EVIDENCE, hashes, STEP_FILE, 2**18)
        cls.steps = decompress(cls.member)
        cls.path = decode(cls.steps)

    def test_chain(self):
        rows = lower(self.sites, self.groups, self.graph)
        self.assertEqual(rows[:3], [(8, "R1"), (218, "L276"), (604, "R1460")])
        self.assertEqual(trace(self.path, self.sites), CROSSINGS)
        self.assertEqual(digest(coordinates(self.path)), RAW_HASH)

    def test_extra_marks(self):
        # Keep the same number of marks, but let the target be reachable
        # immediately or from an adjacent marked component in one crossing.
        for name in ("R1460", "L276"):
            groups = deepcopy(self.groups)
            old = next(g for g in groups if g[0] == name[0] and groups[g][2])
            groups[old][2], groups[name][2] = False, True
            with self.assertRaisesRegex(ValueError, "fewer than two"):
                lower(self.sites, groups, self.graph)

    def test_alternative_groups_and_edges(self):
        start, via, end = CHAIN
        # Give the first group another route through a different left group.
        other = next(g for g in self.graph[end] if g != via)
        altered = deepcopy(self.graph)
        altered[other][start] += 1
        altered[start][other] += 1
        with self.assertRaisesRegex(ValueError, "unique two-crossing"):
            lower(self.sites, self.groups, altered)
        # Remove one individual edge, leaving the group chain intact.
        altered = deepcopy(self.graph)
        altered[via][end] -= 1
        altered[end][via] -= 1
        with self.assertRaisesRegex(ValueError, "multiplicities"):
            lower(self.sites, self.groups, altered)

    def test_opposite_strips(self):
        group = self.groups[CHAIN[0]]
        with self.assertRaisesRegex(ValueError, "opposite strips"):
            separate({"groups": [group]}, {"groups": [group]})

    def test_wrong_jump_or_group(self):
        with self.assertRaisesRegex(ValueError, "illegal jump 1"):
            decode(b"\xff"+self.steps[1:])
        with self.assertRaisesRegex(ValueError, "endpoint"):
            decode(self.steps[:-1])
        with self.assertRaisesRegex(ValueError, "crossing jumps"):
            trace(self.path[1:], self.sites)
        wrong = dict(self.sites)
        wrong[CROSSINGS[0][1]] = "R1460"
        with self.assertRaisesRegex(ValueError, "itinerary"):
            trace(self.path, wrong)

    def test_composite_landing(self):
        # Swap jumps two and three. Endpoints, lengths and seam jumps stay fixed.
        steps = self.steps[:1]+self.steps[2:3]+self.steps[1:2]+self.steps[3:]
        path = decode(steps)
        self.assertEqual(path[2], (453571325, 724774502))
        self.assertEqual(path[3:], self.path[3:])
        with tempfile.TemporaryDirectory() as folder:
            file = Path(folder)/"permuted.json"
            file.write_bytes(coordinates(path))
            # Bypass the digest deliberately to test the arithmetic.
            run = subprocess.run([sys.executable, "-B", str(HERE.parent/"direct-walk"/"verify.py"),
                                  "--candidate", str(file), "--tip", *map(str, TIPS[-1])],
                                 capture_output=True, text=True)
            self.assertNotEqual(run.returncode, 0)
            self.assertIn("nonprime vertex at 2", run.stderr)

    def test_single_member(self):
        for bad in (self.member[:-1], self.member+b"\0", self.member*2):
            with self.assertRaises((ValueError, zlib.error)):
                decompress(bad)


if __name__ == "__main__":
    unittest.main()
