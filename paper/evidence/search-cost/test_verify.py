"""Negative controls for the compact history. Run directly with Python 3.9+."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import verify


class History(unittest.TestCase):
    def test_original(self):
        result = verify.check(*verify.load(verify.HERE))
        self.assertEqual(str(result["Both full campaigns"][-1]), "12:51:08")
        self.assertEqual(str(result["May 8 through row 31"][-1]), "2:51:07")

    def test_changed_bytes(self):
        with TemporaryDirectory() as tmp:
            folder = Path(tmp)
            for name in ("runs.csv", "campaigns.json", "SHA256SUMS"):
                (folder / name).write_bytes((verify.HERE / name).read_bytes())
            for name in ("runs.csv", "campaigns.json"):
                path = folder / name
                original = path.read_bytes()
                path.write_bytes(original + b" ")
                with self.assertRaisesRegex(ValueError, "checksum"):
                    verify.load(folder)
                path.write_bytes(original)

    def test_reject_edited_data_even_without_checksum(self):
        for field, value in (
            ("engine_s", "318.397060259"), ("row", "30"), ("samples", "511"),
            ("r_inner", "72739561"), ("ingested", "28855586"), ("verdict", "SPANNING"),
            ("checkpoint_utc", "2026-05-08T02:56:29Z"), ("checkpoint", "moved"),
        ):
            with self.subTest(field=field):
                metadata, rows = verify.load(verify.HERE)
                rows[90][field] = value
                with self.assertRaises(ValueError):
                    verify.check(metadata, rows)

    def test_wrong_window_and_build(self):
        for field, value in (("end_utc", "2026-05-07T20:24:01Z"), ("generator_commit", "0" * 40)):
            metadata, rows = verify.load(verify.HERE)
            metadata["windows"][0][field] = value
            with self.assertRaises(ValueError):
                verify.check(metadata, rows)

    def test_missing_or_repeated_row(self):
        metadata, rows = verify.load(verify.HERE)
        for broken in (rows[:-1], rows[:-1] + [rows[0]]):
            with self.assertRaises(ValueError):
                verify.check(metadata, broken)


if __name__ == "__main__":
    unittest.main()
