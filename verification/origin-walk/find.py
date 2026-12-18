"""Find a walk to a specified prime. No input path, sieve table or GPU.

Use one translation unit and one CPU. A failed search makes no mathematical
claim. Completed legs can be passed to --resume. Check the result separately.
"""
from __future__ import annotations

from argparse import ArgumentParser
from hashlib import sha256
from math import isqrt
from pathlib import Path
from subprocess import run
import time

TRIPS = {
    34: ((3_587_889, 24_023_000), 23_500_000),
    36: ((33_129_139, 58_086_090), 66_500_000),
}


def need(value, reason):
    if not value:
        raise ValueError(reason)


def leg(file, tip, r, k=34):
    m = isqrt(k)
    limit = sum(z*z for z in TRIPS[k][0])
    first, marker, steps = file.read_bytes().partition(b'\n')
    need(marker and len(first) <= 22 and steps, "missing leg data")
    x, y = start = tuple(map(int, first.split()))
    n = x*x + y*y
    need(0 <= x <= y and n <= limit, "bad inner coordinates")
    need((r > 0 and r*r <= n <= r*r+k+isqrt(4*k*r*r)) or (r == 0 and start == (1, 1)),
         "bad inner endpoint")
    for v in steps:
        a, b = divmod(v, 2*m+1)
        a -= m
        b -= m
        need(0 < a*a + b*b <= k, "bad jump")
        x, y = x+a, y+b
        need(0 <= x <= y and x*x + y*y <= limit, "outside disk")
    need((x, y) == tip, "bad outer endpoint")
    return start, steps


def compute(k, binary, cap, root, tip, inner, more, key, resume):
    raw = root / (key + '.jumps')
    partial = root / (key + '.tmp')
    log = root / (key + '.log')
    if not (resume and raw.is_file()):
        now = time.monotonic()
        print("Searching from", tip, "to", inner, *more, flush=True)
        with log.open('w') as err, partial.open('wb') as out:
            job = run([str(binary), str(k), str(tip[0]), str(tip[1]), str(inner), str(cap), *more],
                      stderr=err, stdout=out)
        need(job.returncode == 0, f"no result, check {log}")
        print("Elapsed %.2f s" % (time.monotonic()-now), flush=True)
        start, steps = leg(partial, tip, inner, k)
        partial.replace(raw)
    else:
        start, steps = leg(raw, tip, inner, k)
    print(key, start, 'to', tip, len(steps), 'jumps', sha256(steps).hexdigest(), flush=True)
    return start, steps


def main():
    p = ArgumentParser(description=__doc__)
    p.add_argument('--k', type=int, choices=TRIPS, required=True)
    p.add_argument('binary', type=Path)
    p.add_argument('directory', type=Path)
    p.add_argument('--memory', type=int, default=2600, help='search memory budget in MiB')
    p.add_argument('--resume', action='store_true', help='reuse saved legs from this computation')
    p.add_argument('--narrow', type=int, metavar='SIDE',
                   help='follow up the first walk with a breadth-first search')
    opt = p.parse_args()
    if opt.narrow is not None and (not 128 <= opt.narrow <= 8192 or opt.narrow % 128):
        p.error('choose a multiple of 128 from 128 to 8192')
    root = opt.directory.resolve()
    root.mkdir(parents=True, exist_ok=True)
    end, first = TRIPS[opt.k]
    start = end
    parts = []
    for inner in range(first, -1, -500_000):
        start, step = compute(opt.k, opt.binary.resolve(), opt.memory, root, start, inner,
                              [], str(inner), opt.resume)
        parts.append(step)
    data = b''.join(reversed(parts))
    track = root / 'first.steps'
    if opt.resume and track.is_file():
        need(track.stat().st_size == len(data) and track.read_bytes() == data,
             "saved first walk differs from the concatenated legs")
    else:
        track.write_bytes(data)
    print(track, len(data), sha256(data).hexdigest(), flush=True)
    if opt.narrow:
        _, data = compute(opt.k, opt.binary.resolve(), opt.memory, root, end, 0,
                          [str(opt.narrow), str(track)], f'near-{opt.narrow}', opt.resume)
        (root / f'near-{opt.narrow}.steps').write_bytes(data)


if __name__ == '__main__':
    main()
