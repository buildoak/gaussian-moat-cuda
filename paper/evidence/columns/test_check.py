"""A few ways of getting across the strip too easily."""
import unittest

import check as c


class Strip(unittest.TestCase):
    def setUp(self):
        self.shape = c.read('boundary.json')
        self.divs = c.table('divisors.txt')
        self.fan = c.table('neighborhood.txt')

    def verify(self):
        c.boundary(self.shape, self.divs, self.fan)

    def test_three_dots(self):
        self.verify()
        self.assertEqual(len({p for p in (c.P, c.Z, c.Q) if c.gaussian(p)}), 3)

    def test_one_unit_down(self):
        # Both jumps now cost 17. What is the prime divisor?
        p = (450, 60_010_450)
        self.assertEqual((c.gap(c.P, p), c.gap(p, c.Q)), (17, 17))
        self.assertEqual(c.norm(p) % 2, 0)
        doc = c.read('narrow.json')
        doc['path'][2687]['b'] -= 1
        with self.assertRaisesRegex(ValueError, 'composite at'):
            c.walk(doc, 450)

    def test_erase_z(self):
        doc = c.read('narrow.json')
        doc['path'].pop(2687)
        with self.assertRaisesRegex(ValueError, 'jump to'):
            c.walk(doc, 450)

    def test_no_rounding(self):
        doc = c.read('narrow.json')
        doc['path'][0]['a'] = 269.0
        with self.assertRaisesRegex(ValueError, 'integer coordinates'):
            c.walk(doc, 450)

    def test_one_site_less(self):
        # Z can still be reached but the vertical jump from P now leaves B.
        self.shape['B'][449] -= 1
        with self.assertRaisesRegex(ValueError, 'escape'):
            self.verify()

    def test_one_divisor_missing(self):
        self.divs[-1].pop()
        with self.assertRaisesRegex(ValueError, 'wrong divisor row'):
            self.verify()

    def test_axis(self):
        self.assertEqual(self.divs[0], [0, 0, 0, 0, 3, 0, 0])
        self.divs[0][4] = 0
        with self.assertRaisesRegex(ValueError, r'divisor for \(0, 60010431\)'):
            self.verify()

    def test_off_axis(self):
        self.divs[1][1] = 1
        with self.assertRaisesRegex(ValueError, 'divisor for'):
            self.verify()

    def test_hidden_neighbour(self):
        self.fan[-1][-1] = 0
        with self.assertRaisesRegex(ValueError, 'divisor for'):
            self.verify()

    def test_duplicate_key(self):
        with self.assertRaisesRegex(ValueError, 'duplicate field'):
            c.unique([('a', 449), ('a', 450)])


if __name__ == '__main__':
    unittest.main()
