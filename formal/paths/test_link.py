# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the three pinned inputs and the boundary between preparation and proof."""

import argparse
import csv
import hashlib
import json
import math
import tempfile
import unittest
from pathlib import Path

import link


class Inputs(unittest.TestCase):
    def test_recorded_coordinates(self):
        with (link.HERE / "inputs.csv").open(newline="") as file:
            rows = list(csv.DictReader(file))
        self.assertEqual([row["case"] for row in rows], list(link.LINKS))
        for row in rows:
            with self.subTest(case=row["case"]):
                a = argparse.Namespace(case=row["case"], out=link.HERE)
                link.select(a)
                self.assertEqual(row["json_sha256"], a.sha256)
                walk = link.v.read_route(a.input, a.sha256)
                self.assertEqual(walk.geometry, " ".join(map(str, a.geometry)))
                count = len(walk.points) - 1
                self.assertEqual(count, int(row["jumps"]))
                self.assertEqual(math.ceil(count / link.v.JUMPS_PER_PIECE), int(row["pieces"]))
                raw = "".join(f"{x},{y}\n" for x, y in walk.points).encode("ascii")
                self.assertEqual(hashlib.sha256(raw).hexdigest(), row["coordinate_sha256"])

                # The calibration list ends one jump before the point in the proof.
                x, y = walk.points[-1]
                if a.case == "high":
                    x -= 1
                    y += 5
                folder = link.adjacent.WALKS.parent / "evidence"
                scan = json.loads((folder / f"{a.case}.json").read_bytes())
                self.assertEqual(scan["farthest"], [x, y])
                m = x * x + y * y
                self.assertEqual(scan["max_inner_connected_norm_sq"], m)
                k, r, outer = a.geometry
                self.assertEqual((scan["k_sq"], scan["inner"]), (k, r))
                t = scan["first_outer_without_candidate_crossing"] - 1
                self.assertEqual(t, outer + (5 if a.case == "high" else 0))
                self.assertGreater(scan["outer"], t)
                for radius in (t, t + 1):
                    threshold = radius**2 + k - math.isqrt(4 * k * radius**2)
                    self.assertEqual(m >= threshold, radius == t)

    def test_manifest_changes(self):
        with (link.HERE / "inputs.csv").open(newline="") as file:
            row = next(csv.DictReader(file))
        with tempfile.TemporaryDirectory() as temp:
            a = argparse.Namespace(case=row["case"], out=Path(temp))
            link.select(a)
            state = {
                "json": a.sha256,
                "geometry": " ".join(map(str, a.geometry)),
                "coordinate_sha256": row["coordinate_sha256"],
                "manifest_sha256": row["manifest_sha256"],
                **{key: int(row[key]) for key in ("jumps", "pieces", "certificates")},
            }
            file = a.out / "READY.json"
            file.write_text(json.dumps(state))
            link.match_inputs(a)
            for key in state:
                with self.subTest(changed=key):
                    file.write_text(json.dumps({**state, key: "altered"}))
                    with self.assertRaises(ValueError):
                        link.match_inputs(a)
            self.assertFalse((a.out / "LINKED.json").exists())


if __name__ == "__main__":
    unittest.main()
