"""Check the shipped tables and the K40 example. Optionally replay the 64-bit list."""
from __future__ import annotations

import argparse
import hashlib
import math
import os
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
TILES = HERE.parents[2] / 'tiles-maxxing'
GPU = TILES / 'cuda-campaign-v2-sqrt-36/include'
CPU = TILES / 'cpp-campaign-v2/include'
TABLES = [GPU / 'cuda_campaign/fj64_table.cuh', CPU / 'campaign/fj64_table.h',
          HERE.parents[2] / 'legacy/campaign-sqrt-40/tile_cuda_multi_kernel/include/fj64_262k_table.h']
TABLE_SHA = '92b8b0ea7ae8703a3fae4f7a1581dd0d04e041bde4eb1d23621a8f39846e909c'
EPSTEIN_SHA = 'bed45835a46a5b7e404150d3e7168b5f683fe2e51b7d8f01fc75d0945b5e8ed5'
ZIP_SHA = 'a8db0d43c9b04cb1f9d19fc9a87da779c420a6d88f6c2c7b87cde377a7e1f7fe'
TEXT_SHA = '3bf87f9a7fb5f64d0635534bdaee2b1e494f76d85596dcca678dc13e91cd6302'
INNER, OUTER = 855000001, 855262145
Z = 175926686, 836802521
P = 175926685, 836802526
Q = 175926691, 836802520


def require(truth, message):
    if not truth:
        raise ValueError(message)


def read_table(path):
    tables = []
    for raw in re.findall(rb'=\s*\{([\d\s,]+)\}', path.read_bytes()):
        nums = tuple(map(int, raw.strip().rstrip(b',').split(b',')))
        if len(nums) == 262144:
            tables.append(nums)
    require(len(tables) == 1, f'expected one table in {path}')
    data = struct.pack('<262144H', *tables[0])
    require(hashlib.sha256(data).hexdigest() == TABLE_SHA, f'unexpected witness bytes in {path}')
    return tables[0]


def index(n):
    for c in (0x45d9f3b3335b369, 0x3335b36945d9f3b):
        n = ((n ^ (n >> 32)) * c) % (1 << 64)
    return (n ^ (n >> 32)) % 262144


def strong(n, base):
    d = n - 1
    while d % 2 == 0:
        d //= 2
    if pow(base, d, n) == 1:
        return True
    while d < n - 1:
        if pow(base, d, n) == n - 1:
            return True
        d *= 2
    return False


def factors_are_prime(primes):
    # Trial division with shared small divisors. No probable-prime test here.
    limit = math.isqrt(max(primes))
    sieve = bytearray(b'\1') * (limit + 1)
    for p in range(2, math.isqrt(limit) + 1):
        if sieve[p]:
            sieve[p*p::p] = b'\0' * ((limit - p*p)//p + 1)
    small = [p for p in range(2, limit + 1) if sieve[p]]
    for n in primes:
        for p in small:
            if p*p > n:
                break
            require(n % p, 'nonprime factor')


def split(p):
    # Recover one representation of p by Euclidean division, then check it.
    for g in range(2, p):
        root = pow(g, (p - 1)//4, p)
        if root*root % p == p - 1:
            break
    a, b = p, root
    while b*b > p:
        a, b = b, a % b
    c = math.isqrt(p - b*b)
    require(b*b + c*c == p, f'bad decomposition of {p}')
    return b, c


def sites(row):
    # All rows have distinct odd prime factors, checked by screened().
    if any(p % 4 == 3 for p in row):
        return set()
    variants = {(1, 0)}
    for p in row:
        a, b = split(p)
        variants = {(x*a-y*d, x*d+y*a) for x, y in variants for d in (b, -b)}
    result = {tuple(sorted((abs(x), abs(y)))) for x, y in variants}
    require(len(result) == 2**(len(row)-1), 'wrong number of representations')
    for x, y in result:
        require(0 < x < y and x*x+y*y == math.prod(row), 'invalid coordinates')
    return result


def screened(table):
    rows = [tuple(map(int, line.split())) for line in
            (HERE / 'k40-factors.txt').read_text().splitlines()]
    require(len(rows) == 1595 and all(len(row) in (2, 3) and
            len(set(row)) == len(row) and min(row) > 10000 and
            math.prod(row) <= OUTER**2 for row in rows), 'bad factor list')
    factors_are_prime({p for row in rows for p in row})
    expected = []
    points = set()
    counts = {0: 0, 2: 0, 4: 0}
    previous = INNER**2 - 1
    for row in rows:
        n = math.prod(row)
        key = index(n)
        a = table[key]
        require(previous < n <= OUTER**2 and n % 4 == 1, 'bad order or range')
        require(strong(n, 2) and not strong(n, a), f'unexpected test at {n}')
        coordinates = sites(row)
        points.update(coordinates)
        counts[len(coordinates)] += 1
        expected.append(f'K40 {n} {key} {a}\n')
        previous = n
    require(counts == {0: 282, 2: 1304, 4: 9} and len(points) == 2644 and Z in points,
            'wrong K40 geometry')
    print('K40   282 norms absent, 1304 present twice, 9 four times.   2644 sites')
    return expected


def norm(z):
    return z[0]**2 + z[1]**2


def axis():
    # Every composite axis coordinate has a divisor through sqrt(OUTER).
    # This small interval can be checked independently of the 64-bit list.
    prime = bytearray(b'\1') * (OUTER - INNER + 1)
    for p in range(2, math.isqrt(OUTER) + 1):
        start = (-INNER) % p
        prime[start::p] = b'\0' * ((OUTER - INNER - start)//p + 1)
    eligible = range(INNER + (3 - INNER) % 4, OUTER + 1, 4)
    for n in eligible:
        require(strong(n, 2) == bool(prime[n - INNER]), 'axis discrepancy')
    print(f'Axis  {len(eligible)} coordinates tested, no false landing at base 2')


def example(table):
    n = norm(Z)
    require(n == 9046733 * 80823503689 and n % 8 == 5, 'wrong composite')
    d = (n - 1)//4
    require(index(n) == 70807 and table[70807] == 491 and pow(2, 2*d, n) == n-1
            and not strong(n, 491), 'wrong example')
    require(norm((P[0]-Q[0], P[1]-Q[1])) == 72, 'wrong distance')
    for x, y in (P, Q):
        m = norm((x, y))
        require(INNER**2 < m < OUTER**2 and norm((x-Z[0], y-Z[1])) == 26, 'wrong landing')
        # The twelve-base result is used only here. See also FalseBridge.lean.
        require(all(strong(m, a) for a in (2,3,5,7,11,13,17,19,23,29,31,37)), 'bad prime')
        nearby = []
        for i in range(-6, 7):
            for j in range(-6, 7):
                if 0 < i*i+j*j <= 40:
                    q = norm((x+i, y+j))
                    if pow(2, q-1, q) == 1:
                        nearby.append((x+i, y+j))
        require(nearby == [Z], 'unexpected neighbour')
    print('P and Q isolated. Base two would allow P–Z–Q. Slot 70807 holds 491.')


def archive(path, expected):
    with tempfile.TemporaryDirectory() as temp, path.open('rb') as data:
        h = hashlib.sha256()
        for chunk in iter(lambda: data.read(1 << 20), b''):
            h.update(chunk)
        require(h.hexdigest() == ZIP_SHA, 'unexpected 2-SPRP archive')
        exe = Path(temp) / 'check'
        subprocess.run([os.environ.get('CXX', 'c++'), '-O3', '-std=c++20', '-DK_SQ=40',
                        '-Wall', '-Wextra', '-Werror', '-I', GPU, '-I', CPU,
                        HERE / 'check.cpp', '-o', exe], check=True)
        out = Path(temp) / 'measured.txt'
        h = hashlib.sha256()
        with zipfile.ZipFile(data) as z, z.open('2-SPRP-2-to-64.txt') as stream, \
                out.open('wb') as log, subprocess.Popen(
                    [exe, '--norms'], stdin=subprocess.PIPE, stdout=log) as proc:
            for chunk in iter(lambda: stream.read(1 << 20), b''):
                h.update(chunk)
                proc.stdin.write(chunk)
        require(proc.returncode == 0, f'checker failed with status {proc.returncode}')
        require(h.hexdigest() == TEXT_SHA, 'wrong 2-SPRP text')
        lines = out.read_text().splitlines(keepends=True)
        require(lines[:len(expected)] == expected, 'different K40 list, hashes or witnesses')
        report = ''.join(lines[len(expected):])
        require(report == (HERE / 'expected.txt').read_text(), 'different check totals')
        print(report, end='')


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--epstein', type=Path, help='pinned FJ64_262K.cc for comparison')
    cli.add_argument('--zip', type=Path, help='published 2-SPRP-2-to-64.zip')
    args = cli.parse_args()
    table = read_table(TABLES[0])
    for f in TABLES[1:]:
        require(read_table(f) == table, 'table mismatch')
    print('All three tables agree.', TABLE_SHA)
    if args.epstein:
        require(hashlib.sha256(args.epstein.read_bytes()).hexdigest() == EPSTEIN_SHA,
                'unexpected upstream source')
        require(read_table(args.epstein) == table, 'different upstream table')
        print('Every entry agrees with the May 2019 source.')
    expected = screened(table)
    axis()
    example(table)
    if args.zip:
        archive(args.zip, expected)
    else:
        print('To check where the 1595 came from, add --zip 2-SPRP-2-to-64.zip.')


if __name__ == '__main__':
    main()
