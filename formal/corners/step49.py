# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check 49 jumps without Z. The two long crossing files are not needed."""

import argparse
from ast import literal_eval
from functools import cache
from pathlib import Path
import re
import shutil
import sys
import tempfile

# Import the same local proof checker used by the other reconstructions.
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'enclosure'))
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from check import MODULE, require
from paths import verify as walks
import replay

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
MODULES = r'Step49(?:Walk|Check|Sheets|Page[0-9]+|Book|Screen)?'
IMPORTS = re.compile(rf'{MODULE.pattern}|{MODULES}')
P, Z, Q = (449, 60010446), (450, 60010451), (449, 60010454)
OFFSETS = [(a, b) for a in range(-6, 7) for b in range(-6, 7) if 0 < a * a + b * b <= 40]
DIVISOR_BITS = 26


def norm(p):
    x, y = p
    return x * x + y * y


def disk(p):
    x, y = p
    return ((x + a, y + b) for a, b in OFFSETS)


def sheets(start=P, goal=Q, missing=Z, distance=49, sites=1232, number=307200, used=73, cut=29):
    """Propose distances from the start, then count backwards from the goal."""
    # This sieve reaches sqrt(upper). Each coordinate can change by
    # at most six in a jump. The kernel checks any proposed divisor.
    upper = norm((start[0] + 6 * distance, start[1] + 6 * distance))
    trial = walks.divisors(2 * upper)

    @cache
    def witness(p):
        # Zero asks Lean for a separate test. Only the goal and the other
        # sites on a shortest route will actually need Lucas proofs.
        n = norm(p)
        require(0 < p[0] < p[1] and n <= upper, 'outside the search box')
        if p == missing or walks.prime_hint(n):
            return 0
        # factors(m, ...) factors m - 1.
        d = next(walks.factors(n + 1, trial))
        require(1 < d < min(n, 1 << DIVISOR_BITS) and n % d == 0, 'proper divisor')
        return d

    front = [[start]]
    seen = {start}
    words = {}
    for _ in range(distance):
        fresh = set()
        for p in front[-1]:
            # From the low bits upwards, one field per possible
            # displacement in the order used by Local.box.
            word = 0
            for j, q in enumerate(disk(p)):
                d = witness(q)
                word |= d << (DIVISOR_BITS * j)
                if not d and q != missing and q not in seen:
                    fresh.add(q)
            words[p] = word
        front.append(sorted(fresh))
        seen.update(fresh)
    require(goal in front[distance] and len(seen) == sites, 'search sheets')
    # An entry on the short list carries the number of ways to get
    # from there to the goal while advancing one sheet at every jump.
    counts = [None] * (distance + 1)
    counts[distance] = {goal: 1}
    for i in reversed(range(distance)):
        counts[i] = {}
        for p in front[i]:
            ways = sum(counts[i + 1].get(q, 0) for q in disk(p))
            if ways:
                counts[i][p] = ways
    require(counts[0] == {start: number} and sum(map(len, counts)) == used, 'short lists')
    print(f'{len(seen):,} candidates. {len(words):,} disks of {len(OFFSETS)} offsets.', flush=True)
    print(
        f'Short lists at jumps {cut} and {cut + 1}',
        list(counts[cut]),
        list(counts[cut + 1]),
        flush=True,
    )
    return front, [list(row.items()) for row in counts], words


def source(work, name, dependency, lines):
    text = '\n'.join(
        [
            f'import {dependency}',
            '',
            'namespace TileOp.Step49',
            'open Radial Lucas',
            'set_option Elab.async false',
            'set_option maxRecDepth 8192',
            'set_option maxHeartbeats 2000000',
            '',
            *lines,
            '',
            'end TileOp.Step49',
            '',
        ]
    )
    path = work / (name + '.lean')
    path.write_text(text, encoding='utf-8')
    return path.read_text(encoding='utf-8')


def emit_sheets(work, front, weights):
    lines = []
    for name, kind, table in [('candidates', 'Point', front), ('counts', '(Point × Nat)', weights)]:
        lines.append(f'def {name} : Nat → List {kind}')
        lines.extend(f'  | {i} => {row}' for i, row in enumerate(table))
        lines.extend(['  | _ => []', ''])
    lines.append('def sheets : Sheets := book candidates counts')
    text = source(work, 'Step49Sheets', 'Step49Check', lines)
    rows = re.findall(r'^  \| (\d+) => (.+)$', text, re.M)
    require(
        [(int(k), literal_eval(row)) for k, row in rows]
        == list(enumerate(front)) + list(enumerate(weights)),
        'read back the sheets',
    )


def coverage(work, front, words):
    """Split the checks solely to keep kernel reductions small."""
    prior = 'Step49Sheets'
    lines = ['theorem done0 : Done sheets 0 := zero sheets', '']
    read = []
    for i, row in enumerate(front[:-1]):
        pieces = []
        for j in range(0, len(row), 10):
            batch = row[j : j + 10]
            part = f'part{i}_{j}'
            pieces.append(part)
            lines.extend(
                [
                    f'private theorem {part} : Checked sheets {i} {batch} :=',
                    '  check ['
                    + ',\n    '.join(hex(words[p]) for p in batch)
                    + '] (by decide +kernel)',
                ]
            )
        proof = walks.balanced(pieces, lambda a, b: f'(join {a} {b})')
        lines.extend([f'theorem done{i + 1} : Done sheets {i + 1} := extend done{i} {proof}', ''])
        if (i + 1) % 7 == 0 or i + 2 == len(front):
            name = f'Step49Page{(i + 7) // 7}'
            text = source(work, name, prior, lines)
            read.extend(int(v, 16) for v in re.findall(r'0x[0-9a-f]+', text))
            prior = name
            lines = []
    require(
        not lines and read == [words[p] for row in front[:-1] for p in row],
        'read back the divisors',
    )
    return prior


def data(work, front, weights, words):
    emit_sheets(work, front, weights)
    prior = coverage(work, front, words)
    ps = [p for row in weights for p, _ in row]
    certs = walks.lucas([norm(p) for p in ps])
    print('Lucas certificates', len(certs), flush=True)
    lines = []
    for n, (a, fs) in sorted(certs.items()):
        refs = ','.join(f'p{q}' for q in fs)
        lines.append(f'private def p{n} := certify {n} {a} [{refs}] rfl')
    lines.extend(
        [
            '',
            'theorem complete : Sound sheets :=',
            f'  sound done{len(front) - 1} [' + ',\n    '.join(f'p{norm(p)}' for p in ps) + ']',
            '    (by decide +kernel) (by decide +kernel) (by decide +kernel)',
            '    (by decide +kernel) (by decide +kernel)',
        ]
    )
    source(work, 'Step49Book', prior, lines)


def generate(work):
    for name in ('Step49Walk.lean', 'Step49Check.lean', 'Step49.lean', 'Step49Screen.lean'):
        shutil.copyfile(HERE / name, work / name)
    data(work, *sheets())


def run(work, sources):
    generate(work)
    order = replay.prepare(work, 'Step49Screen', IMPORTS)
    if sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    replay.verify(work, order, 'The detour without Z')
    print('PASS 49 jumps. 307,200 shortest walks. 73 sites. Jump 30 goes straight up four units.')
    print('PASS One shortest walk per pixel. 640 columns and 480 rows.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, help='keep the proof in a new directory')
    parser.add_argument('--sources', action='store_true', help='generate only, requires --out')
    args = parser.parse_args()
    if args.out:
        folder = args.out.resolve()
        require(not folder.is_relative_to(FORMAL.parent), 'save outside the repository')
        folder.mkdir(exist_ok=False, parents=True)
        run(folder, args.sources)
    elif args.sources:
        parser.error('--sources requires --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-step49-') as tmp:
            run(Path(tmp).resolve(), False)
