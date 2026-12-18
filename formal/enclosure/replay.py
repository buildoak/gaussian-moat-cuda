"""Check the 386 intervals, a maximum and a walk that attains it.

Use Python 3.10+ and Lean 4.22.0 on PATH. This program builds the full
import closure from source. It reads neither Tinsman's deposit nor any
output from the large sweep. Run quick.py for the short arithmetic check.
"""
from collections import Counter
from graphlib import TopologicalSorter
from hashlib import sha256
from pathlib import Path
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile

import census
import columns
import quick
import road

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
sys.path.insert(0, str(FORMAL))
from check import index, inspect, MODULE, require

FIXED = ('Enclosure', 'Dilation', 'Defence', 'Check', 'Entry', 'Seeds', 'Census',
         'Footprint', 'Best', 'Result')
GENERATED = ('Atlas', 'Windows', 'Boundary', 'CensusData', 'Journey', 'Approach')
MODULES = re.compile(rf"(?:{MODULE.pattern}|Proof[0-9]{{3}}|{'|'.join(FIXED + GENERATED)})")


def read_back(work, path, rows):
    """A valid proof of a different drawing or a different walk would not do."""
    abc = (work / 'Windows.lean').read_text(encoding='utf-8').split('def Here')[0]
    items = [tuple(map(int, t)) for t in re.findall(r'\((\d+),(\d+),(\d+)\)', abc)]
    require(items == [tuple(map(int, l.split())) for l in columns.INPUT.read_bytes().splitlines()],
            'Lean interval list')
    trip = []
    for mod,first in [('Approach',(39409466,53308589)),('Journey',(39409741,53308694))]:
        text = (work / (mod+'.lean')).read_text(encoding='utf-8')
        trip.append(first)
        for steps in re.findall(r'Steps\d+ : List Point :=\s*(\[.*?\])', text, re.S):
            trip.extend(tuple(map(int, t)) for t in re.findall(r'\((\d+),\s*(\d+)\)', steps))
    require(path == trip, 'Lean walk')

    def decode(length, hexword, paired):
        word = int(hexword, 16)
        out = []
        for _ in range(length):
            y = word % 2**26
            word >>= 26
            if paired:
                out.append([y, word % 2**26])
                word >>= 26
            else:
                out.append(y)
        require(word == 0, 'unread high bits')
        return out

    atlas = (work / 'Atlas.lean').read_text(encoding='utf-8')
    cells = re.findall(r'column (\d+) (0x[0-9a-f]+) (\d+) (0x[0-9a-f]+)', atlas)
    for (_, a, b), (n, u, m, v) in zip(rows, cells, strict=True):
        require(a == decode(int(n), u, True) and b == decode(int(m), v, True),
                'Lean drawing')
    ds = []
    for file in sorted(work.glob('Proof*.lean')):
        text = file.read_text(encoding='utf-8')
        for x, n, u in re.findall(r'Good atlas (\d+) :=\s+admits_sound (\d+) (0x[0-9a-f]+)', text):
            ds.append((int(x), decode(int(n), u, False)))
    require(ds == list(columns.divisors(rows).items()), 'Lean divisors')


def generate(work, refactor):
    rows, path = quick.check()
    for base in FIXED:
        shutil.copyfile(HERE / (base+'.lean'), work / (base+'.lean'))
    count = columns.emit(work, rows, refactor)
    print('Column proof files', count, flush=True)
    print('Lucas certificates for the census', census.emit(work, FORMAL), flush=True)
    print('Lucas certificates for the two walks', road.emit(work, FORMAL, path), flush=True)
    read_back(work, path, rows)


def prepare(work, root='Result', allowed=MODULES):
    """Only allow imports from this problem, the fixed library and Std."""
    pending = [root]
    graph, body = {}, {}
    while pending:
        key = pending.pop()
        if key in graph:
            continue
        src = work / (key.replace('.', '/')+'.lean')
        if key.startswith('TileOp.'):
            src.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(FORMAL / src.relative_to(work), src)
        imports, names = index(src.read_text(encoding='utf-8'), modules=allowed)
        graph[key] = [k for k in imports if k != 'Std']
        body[key] = src, names
        pending.extend(graph[key])
    require({s for s, _ in body.values()} == set(work.rglob('*.lean')), 'unused Lean file')
    stream = sha256()
    for key in sorted(graph):
        stream.update(key.encode()+b'\0'+body[key][0].read_bytes()+b'\0')
    print('Source SHA-256', stream.hexdigest(), flush=True)
    return [body[k] for k in TopologicalSorter(graph).static_order()]


def verify(work, order, label='The enclosure and the walk'):
    want = (FORMAL / 'lean-toolchain').read_text().strip().split(':v')[-1]
    version = subprocess.check_output(['lean','--version'], cwd=FORMAL, text=True).strip()
    require(f'version {want},' in version, f'expected Lean {want}, got {version}')
    print(version, flush=True)
    part, total = Counter(), Counter()
    env = dict(os.environ, LEAN_PATH=str(work), LEAN_NUM_THREADS='1')
    for src, names in order:
        original = src.read_bytes()
        require(b'#print axioms' not in original, 'duplicate audit request')
        appended = '\n' + ''.join(f'#print axioms {name}\n' for name, _ in names)
        cmd = ['lean', '--root='+str(work), '--trust=0', '-j1', '-s131072',
               '-DautoImplicit=false', '-DwarningAsError=true',
               '-o', str(src.with_suffix('.olean')), str(src)]
        try:
            src.write_bytes(original+appended.encode())
            result = subprocess.run(cmd, cwd=FORMAL, env=env, text=True, stdout=subprocess.PIPE)
        finally:
            src.write_bytes(original)
        if result.returncode:
            print(result.stdout)
            result.check_returncode()
        counts = inspect(result.stdout, names)
        total.update(counts)
        if src.parent == work:
            part.update(counts)
        print('PASS', src.relative_to(work), f'({len(names)})', flush=True)
    print(label, dict(sorted(part.items())))
    print('With all dependencies', dict(sorted(total.items())))


def run(work, args):
    generate(work, args.refactor)
    order = prepare(work)
    if args.sources:
        print('Source generation and readback only. No Lean proof checked.')
    else:
        verify(work, order)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, help='keep the proof in a new directory')
    parser.add_argument('--sources', action='store_true', help='generate only, requires --out')
    parser.add_argument('--refactor', action='store_true',
                        help='recompute even the least divisors of the margin by trial division')
    opt = parser.parse_args()
    if opt.out:
        dst = opt.out.resolve()
        dst.mkdir(parents=True, exist_ok=False)
        run(dst, opt)
    elif opt.sources:
        parser.error('--sources requires --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-enclosure-') as name:
            run(Path(name).resolve(), opt)
