"""Small complete controls. Does the search really take us back to 1+i?"""
from collections import deque
from hashlib import sha256
from math import isqrt
import gzip
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import zlib

import bypass
import find
import meeting
import verify

HERE = Path(__file__).resolve().parent


def trial(n):
    return n >= 2 and all(n % d for d in range(2, isqrt(n)+1))


def controls(k=34):
    dots = {(a, b) for b in range(70) for a in range(b+1)
            if (trial(a*a+b*b) if a else b % 4 == 3 and trial(b))}
    distance, queue = {(1, 1): 0}, deque([(1, 1)])
    while queue:
        x, y = queue.popleft()
        for a, b in dots:
            if (a, b) not in distance and (a-x)**2+(b-y)**2 <= k:
                distance[a, b] = 1 + distance[x, y]
                queue.append((a, b))
    return distance


class TwoBounds(unittest.TestCase):
    def test_keep_the_same_outer_circle(self):
        def load(name):
            return json.loads((meeting.EVIDENCE/name).read_bytes())
        narrow = load('tip36.json')['record']
        wide = load('wide36.json')
        walk = json.loads((HERE/'k36.json').read_bytes())
        self.assertEqual(narrow['outer'], wide['outer'])
        self.assertEqual(meeting.compare(36, wide, walk), 72_573_363)
        # Even putting the desired bit into the file cannot rescue this bound.
        with self.assertRaisesRegex(ValueError, 'reaches the outer collar'):
            meeting.upper(36, dict(narrow, result=wide['result']))
        with self.assertRaisesRegex(ValueError, 'wrong search'):
            meeting.upper(36, dict(wide, scope='PARTIAL'))
        with self.assertRaisesRegex(ValueError, 'wrong destination'):
            meeting.compare(36, wide, dict(walk, end=narrow['farthest']))

    def test_outer_edge(self):
        scan = json.loads((meeting.EVIDENCE/'wide36.json').read_bytes())
        R = scan['outer']
        edge = dict(scan, farthest=[0, R-6], max_inner_connected_norm_sq=(R-6)**2)
        with self.assertRaisesRegex(ValueError, 'reaches the outer collar'):
            meeting.upper(36, edge)
        scan = json.loads((meeting.EVIDENCE/'tip34.json').read_bytes())['record']
        self.assertEqual(meeting.upper(34, scan), (589_977_476_476_321, 589_977_486_672_476))


class Bypass(unittest.TestCase):
    def test_diamond(self):
        # A back edge, two two-step routes, one longer detour.
        graph = ((1, 2, 3), (0, 4), (0, 4), (0, 5), (1, 2, 5), (3, 4))
        edges = graph.__getitem__
        d, w = bypass.ball(0, 1, edges)
        self.assertEqual(set(d), {0, 1, 2, 3})
        d, w = bypass.ball(0, 3, edges)
        self.assertEqual(d[4], 2)
        self.assertEqual(w[4], 2)
        self.assertEqual(bypass.marked(d, 4, edges), [[0], [1, 2], [4]])

    def test_split(self):
        self.assertEqual(bypass.meet(), ([1587, 1524], [109200, 38880]))
        d, w = bypass.ball(bypass.S, 122)
        for end in bypass.TARGETS:
            self.assertNotIn(end, d)
        self.assertEqual(d[bypass.M], 56)
        self.assertEqual(w[bypass.M], 109200)
        self.assertEqual(len(bypass.neighbours(bypass.S)), 1)
        with self.assertRaises(ValueError):
            bypass.admissible((0, 3))


class TinyWalks(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = tempfile.TemporaryDirectory()
        cls.root = Path(cls.work.name)
        cls.steps = cls.root/'control.steps'
        for name in ('origin', 'check'):
            subprocess.run([os.environ.get('CXX', 'c++'), '-std=c++17', '-O3',
                            '-Werror', '-Wall', '-Wextra', str(HERE/(name+'.cpp')),
                            '-o', str(cls.root/name)], check=True)

    @classmethod
    def tearDownClass(cls):
        cls.work.cleanup()

    def run_tip(self, tip, inner=0, tight=False, k=34):
        argv = [str(self.root/'origin'), str(k), *map(str, tip), str(inner), '96']
        if tight:
            argv.extend(['128', str(self.steps)])
        return subprocess.run(argv, capture_output=True, timeout=10)

    def test_primes(self):
        for n in range(65537):
            self.assertEqual(verify.prime(n), trial(n), n)
        for composite in (3215031751, 341550071728321, 3057601, 561, 1729):
            self.assertFalse(verify.prime(composite))
        for _, n, _ in verify.TARGETS.values():
            self.assertTrue(verify.prime(n))

    def test_search(self):
        for k in (34, 36):
            distances = controls(k)
            for tip in [(0, 19), (4, 9), (17, 42), (20, 41), (19, 44)]:
                for tight in (False, True):
                    job = self.run_tip(tip, tight=tight, k=k)
                    self.assertEqual(job.returncode, 0, job.stderr)
                    self.assertTrue(job.stdout.startswith(b'1 1\n'))
                    data = job.stdout[4:]
                    self.steps.write_bytes(data)
                    facts = verify.track(data, tip, k=k)
                    self.assertGreaterEqual(facts['jumps'], distances[tip])
                    if tight:
                        self.assertEqual(facts['jumps'], distances[tip])
                        # A route via y >= 70 cannot improve this bound.
                        self.assertLessEqual(facts['jumps'], 12)

    def test_two_legs(self):
        tip = 17, 42
        data = []
        for r in (22, 0):
            job = self.run_tip(tip, r)
            self.assertEqual(job.returncode, 0, job.stderr)
            leg = self.root / f'{r}.jumps'
            leg.write_bytes(job.stdout)
            tip, steps = find.leg(leg, tip, r)
            data.append(steps)
        verify.track(data[1]+data[0], (17, 42))

    def test_damage(self):
        for tip in [(2, 8), (18, 42), (3, 1), (1, 1), (0, 13)]:
            job = self.run_tip(tip)
            self.assertNotEqual(job.returncode, 0, tip)
            self.assertFalse(job.stdout)
        for data in (b'', bytes([60]), bytes([255]), bytes([72]), bytes([61]), bytes([1, 1])):
            with self.assertRaises(ValueError):
                verify.track(data)
            job = subprocess.run([str(self.root/'check'),'34'], input=data, capture_output=True)
            self.assertNotEqual(job.returncode, 0)
        self.steps.write_bytes(bytes([60]))
        self.assertNotEqual(self.run_tip((17, 42), tight=True).returncode, 0)
        # (1, 1) to (2, 2) is a perfectly legal distance to a composite.
        with self.assertRaisesRegex(ValueError, 'composite'):
            verify.track(bytes([72]), (2, 2))
        with self.assertRaisesRegex(ValueError, 'bad jump'):
            verify.track(bytes([120]), (6, 6))

    def test_rejected_walk(self):
        # The screen lets two composites through on the proposed last
        # leg. Insist on a fresh calculation before writing *any* steps.
        cmd = [str(self.root/'origin'), '34', '70786', '494969', '0', '256']
        job = subprocess.run(cmd, capture_output=True, timeout=90, check=True)
        self.assertIn(b'Rejected at 250 after 42,1115 landing=45,1118 norm=1251949', job.stderr)
        self.assertIn(b'2 composite landings in 145675 jumps.', job.stderr)
        self.assertTrue(job.stdout.startswith(b'1 1\n'))
        self.assertEqual(len(job.stdout[4:]), 145677)
        self.assertEqual(sha256(job.stdout[4:]).hexdigest(),
                         '5083ccd0425f5ba7e2c4e7f39946ee00e7383018a76e5933103c4b1505f7ceb5')
        n = 45**2 + 1118**2
        self.assertEqual(n, 409*3061)
        self.assertEqual(pow(2, (n-1)//2, n), n-1)
        self.assertFalse(verify.prime(n))

    def test_envelope(self):
        packed = self.root/'test.gz'
        good = gzip.compress(b'\x77')
        packed.write_bytes(good)
        self.assertEqual(verify.unpack(packed), b'\x77')
        for bad in (b'', b'\x01', good[:-1], good+b'\0', good+good,
                    good[:-8]+bytes(8)):
            packed.write_bytes(bad)
            with self.assertRaises((ValueError, zlib.error)):
                verify.unpack(packed)

    def test_same_composite(self):
        # Even with the much closer destination of §6.15 we encounter
        # the same two failures. The lengths do not warn us.
        rows = [
            (False, 185, "410,813", 195,
             "401d0154eb9f26e4fe293ef50a1c178281b8a4d78bc0f2a55697fd2d4df2192b"),
            (True, 178, "409,814", 188,
             "6f1c9a6aeb2442703ee7dadf001fe05d326f023aad26180f7ce327b03edd7b9a"),
        ]
        for tight, j, prev, count, sha in rows:
            job = self.run_tip((434, 855), tight=tight, k=36)
            self.assertEqual(job.returncode, 0, job.stderr)
            reject = (f"Rejected at {j} after {prev} landing=410,819 norm=838861\n"
                      "Next landing 412,823\n"
                      f"1 composite landing in {count} jumps.")
            self.assertIn(reject.encode(), job.stderr)
            self.assertEqual(sha256(job.stdout).hexdigest(), sha)
            self.assertTrue(job.stdout.startswith(b'1 1\n'))
            data = job.stdout[4:]
            # Undo the correction from (410,819) to (413,818).
            proposal = bytearray(data)
            proposal[j-1] += -3*13+1
            proposal[j] += 3*13-1
            self.assertIn(b'Rejected jump bytes SHA-256 ' + sha256(proposal).hexdigest().encode(),
                          job.stderr)
            self.assertEqual(verify.track(data, (434, 855), k=36)['jumps'], count)
            if not tight:
                self.steps.write_bytes(data)
            x, y = 1, 1
            points = [(x, y)]
            for code in data:
                a, b = divmod(code, 13)
                x, y = x+a-6, y+b-6
                points.append((x, y))
            self.assertEqual(points[j-1:j+2], [tuple(map(int, prev.split(','))),
                                               (413, 818), (412, 823)])
        n = 410**2 + 819**2
        self.assertEqual(n, 397*2113)
        self.assertEqual(5*n, 4**11+1)
        self.assertEqual(pow(2, (n-1)//4, n), 2048)
        self.assertEqual(pow(2, (n-1)//2, n), n-1)
        self.assertFalse(verify.prime(n))

    def test_six(self):
        # A direct jump to 7i is too far. Use the axial prime 3i.
        def code(a, b):
            return 13*(a+6)+b+6
        data = bytes([code(-1, 2), code(0, 4)])
        self.assertEqual(verify.track(data, (0, 7), k=36)['jumps'], 2)
        with self.assertRaisesRegex(ValueError, 'composite'):
            verify.track(data+bytes([code(0, 6)]), (0, 13), k=36)
        with self.assertRaisesRegex(ValueError, 'bad jump'):
            verify.track(bytes([code(-1, 6)]), (0, 7), k=36)
        out = subprocess.run([str(self.root/'check'), '36'], input=data, capture_output=True)
        self.assertIn(b'missing final prime', out.stderr)
        # A full-length positive horizontal jump sets the high bit.
        self.assertEqual(code(6, 0), 162)
        sample = data+bytes([code(1, 3), 162])
        self.assertEqual(verify.track(sample, (7, 10), k=36)['full_length'], 1)
        valid = subprocess.run([str(self.root/'check'), '36'], input=sample, capture_output=True)
        self.assertIn(b'jump 4. missing final prime', valid.stderr)
        job = subprocess.run([str(self.root/'check'), '36'], input=bytes([162]), capture_output=True)
        self.assertIn(b'outside checked region', job.stderr)


if __name__ == '__main__':
    unittest.main()
