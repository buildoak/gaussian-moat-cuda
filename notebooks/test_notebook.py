# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Run the six choices offline and check the embedded observations against the records."""

from contextlib import redirect_stdout
import gzip
from hashlib import sha256
from io import BytesIO, StringIO
import json
from pathlib import Path
import unittest
from xml.etree import ElementTree


ROOT = Path(__file__).resolve().parents[1]
NOTEBOOK = ROOT / "notebooks/gaussian-moat.ipynb"
ARCHIVE = ROOT / "paper/evidence/source32/measurements"
CELLS = json.loads(NOTEBOOK.read_text(encoding="utf-8"))["cells"]


def execute(choice=None, width=None, samples=None):
    """Execute complete code cells in order, with a new namespace for every run."""
    namespace, output = {}, StringIO()
    if samples is not None:
        def open_sample(name, mode):
            if (name, mode) != ("samples.tiles.jsonl", "rb"):
                raise AssertionError("Unexpected file request")
            return BytesIO(samples)

        namespace["open"] = open_sample
    with redirect_stdout(output):
        for cell in CELLS:
            if cell["cell_type"] != "code":
                continue
            source = "".join(cell["source"])
            if cell["id"] == "choose":
                if choice is not None:
                    source = source.replace('experiment = "all"', f'experiment = "{choice}"')
                if width is not None:
                    source = source.replace("last_width = 15", f"last_width = {width}")
                if samples is not None:
                    source = source.replace('extra_tile_file = ""',
                                            'extra_tile_file = "samples.tiles.jsonl"')
            exec(compile(source, cell["id"], "exec"), namespace)
    return namespace, output.getvalue()


class Notebook(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.scope, cls.output = execute()

    def test_notebook(self):
        self.assertEqual(len(CELLS), len({cell["id"] for cell in CELLS}))
        for cell in CELLS:
            self.assertIn(cell["cell_type"], ("code", "markdown"))
            if cell["cell_type"] == "code":
                self.assertEqual(cell["outputs"], [])
                self.assertIsNone(cell["execution_count"])
        self.assertEqual(self.scope["extra_tile_file"], "")
        self.assertIn("Completed all", self.output)

    def test_choices(self):
        expected = {
            "impala": "Missed [(4, 5)]",
            "tile": "9/9 partitions and collar marks agree",
            "crossing": "7 jumps verified",
            "moat": "All 1258 pairs across the cut checked",
            "k32": "103,711,267,960 + 634 = 103,711,268,594",
            "transition": "0/9 (15, 32)",
        }
        for choice, marker in expected.items():
            with self.subTest(choice=choice):
                _, output = execute(choice)
                self.assertIn(marker, output)
                self.assertIn(marker, self.output)
                self.assertIn(f"Completed {choice}", output)
                self.assertEqual(output.count("Elapsed including"), 1)
        with self.assertRaises(ValueError):
            execute("invalid")
        with self.assertRaises(ValueError):
            execute("transition", 26)
        self.assertIn("   25      60 ", execute("transition", 25)[1])

    def test_transition(self):
        counts = []
        for radius in range(40, 51):
            points, inner, rim = self.scope["ring"](radius)
            working = inner.intersection(self.scope["search"](points, rim, 4))
            counts.append(len(working))
        self.assertEqual(counts, [7, 4, 4, 4, 4, 2, 1, 1, 0, 0, 0])
        svg = ElementTree.fromstring(self.scope["compare_rings"]())
        self.assertEqual(len(svg.findall("{*}circle")), 63 + 71)
        self.assertEqual(len(svg.findall("{*}polyline")), 1)

    def test_invalid_walks(self):
        verify = self.scope["verify"]
        points, inner, rim = self.scope["ring"](47)
        parent = self.scope["search"](points, inner, 4)
        path = self.scope["trail"](parent, min(rim.intersection(parent)))
        verify(path, 47)
        for bad in ([], path[:-1], path[:1] + path[-1:], path[:1] + path, [(0, 35)] + path[1:]):
            with self.assertRaises(ValueError):
                verify(bad, 47)
        with self.assertRaises(ValueError):
            verify(path, 48)

    def test_labels(self):
        signature = self.scope["signature"]
        original = signature(self.scope["saved_tiles"][1, 2])
        renamed = [[6], [], [6, 5, 6], [6]]
        self.assertEqual(original, signature((renamed, set(), {6})))
        self.assertNotEqual(original, signature((renamed, set(), {5})))
        renamed[2][1] = 6
        self.assertNotEqual(original, signature((renamed, set(), {6})))

    def record(self, case, key, suffix):
        rows = json.loads((ARCHIVE / "records.json").read_bytes())
        row, = [r for r in rows if r["id"] == case]
        profile = row["measurement"]
        self.assertEqual(profile["build"]["commit"], self.scope["gpu_revision"])
        self.assertEqual(profile["device"]["name"], "NVIDIA GeForce RTX 4090")
        self.assertEqual(profile["region"], "full-octant")
        self.assertEqual(profile["radii"]["k_sq"], 32)
        self.assertEqual(profile["radii"]["r_inner"], 101)
        self.assertEqual(profile["radii"]["r_outer"], 768 if case == "r768" else 2823061)
        self.assertFalse(profile["early_exit_taken"])
        for count in ("active", "produced", "ingested"):
            self.assertEqual(profile["tiles"][count], 9 if case == "r768" else 47772405)
        digest = row["original_sha256"][key]
        raw = gzip.decompress((ARCHIVE / f"{digest}.{suffix}.gz").read_bytes())
        self.assertEqual(sha256(raw).hexdigest(), digest)
        return raw

    def test_tile_record(self):
        raw = self.record("r768", "samples.tiles.jsonl", "samples")
        decode = self.scope["decode_samples"]
        self.assertEqual(decode(raw), self.scope["saved_tiles"])
        lines = raw.splitlines()
        for bad in (lines[:-1], lines[1:] + lines[1:2]):
            with self.assertRaises(ValueError):
                decode(b"\n".join(bad))
        altered = json.loads(lines[0])
        altered["tileop"]["tile_flags"] = 1
        with self.assertRaises(ValueError):
            decode(b"\n".join([json.dumps(altered).encode(), *lines[1:]]))

    def test_optional_file(self):
        raw = self.record("r768", "samples.tiles.jsonl", "samples")
        _, output = execute("tile", samples=raw)
        self.assertIn("All nine supplied reports match", output)
        self.assertIn(sha256(raw).hexdigest(), output)
        lines = raw.splitlines()
        altered = json.loads(lines[0])
        altered["tileop"]["inner_flags"][0] ^= 1
        with self.assertRaisesRegex(ValueError, "Mismatch at"):
            execute("tile", samples=b"\n".join([json.dumps(altered).encode(), *lines[1:]]))

    def test_count_records(self):
        raw = self.record("replay32-run1", "source32.json", "census")
        census = json.loads(raw)
        self.assertEqual(census["summary"], self.scope["shell_record"])
        self.assertEqual(census["prefix"], {"collar": 59, "reached": 693, "strict_inner": 634})
        disk = json.loads((ROOT / "verification/whole32/evidence/disk.json").read_bytes())
        self.assertEqual(disk["scope"], "FULL")
        self.assertEqual(disk["k_sq"], 32)
        self.assertEqual(disk["source_sha256"], self.scope["disk_source"])
        for field, value in self.scope["disk_record"].items():
            self.assertEqual(disk[field], value)


if __name__ == "__main__":
    unittest.main()
