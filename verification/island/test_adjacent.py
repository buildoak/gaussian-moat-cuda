"""What would spoil the two pairs? Run from verification/island/."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from adjacent import split
from outline import decode
import verify


class Pairs(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.columns = decode()
        cls.files = {f.name: f.read_text().splitlines() for f in (
            verify.HERE / name for name in
            ("neighbours.txt", "to-c.txt", "to-seed.txt", "from-tip.txt"))}

    def change(self, name, edit, reason):
        with TemporaryDirectory() as temp:
            for key, rows in self.files.items():
                copy = list(rows)
                if name == key:
                    edit(copy)
                (Path(temp)/key).write_text("\n".join(copy)+"\n")
            with patch.object(verify, "HERE", Path(temp)), self.assertRaisesRegex(ValueError, reason):
                verify.adjacent(self.columns)

    def test_factor(self):
        for n, xy in ((5, (1, 2)), (13, (2, 3)), (4_471_475_152_233_857, (34036, 66869081)),
                      (4_471_477_306_918_957, (25266, 66869101))):
            self.assertEqual(split(n), xy)

    def test_wrong_fork(self):
        def swap(lines):
            lines[416], lines[417] = lines[417], lines[416]
        self.change("from-tip.txt", swap, "wrong destinations")

    def test_direct_jump(self):
        self.change("from-tip.txt", lambda a: a.__setitem__(415, "33128488 58085961"),
                    "invalid jump")

    def test_shortcut_on_island(self):
        self.change("to-c.txt", lambda a: a.__setitem__(194, a[195]), "repeated")

    def test_early_stop(self):
        self.change("to-seed.txt", lambda a: a.pop(), "wrong island road")

    def test_missing_column(self):
        changed = self.columns.copy()
        del changed[34036]
        with self.assertRaisesRegex(ValueError, "missing inside square"):
            verify.adjacent(changed)


if __name__ == "__main__":
    unittest.main()
