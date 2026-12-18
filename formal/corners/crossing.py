# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check a crossing of the first two columns in Appendix C.5.

The search programs and the historic detector record play no role here.
We take a coordinate list, supply primality certificates and check the
actual walk, including its largest x and all visits to that line.
"""
import argparse
from pathlib import Path
import re
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
DATA = FORMAL.parent / 'paper/evidence/columns'
sys.path[:0] = [str(FORMAL), str(FORMAL/'enclosure')]
from check import MODULE, require
from paths import verify as walks
import replay

IMPORTS = re.compile(rf'{MODULE.pattern}|Shared|Piece\d+|Crossing|NearAxis|Confined')
# Pin both the incoming file and the pairs read back from the generated Lean.
# The second digest is over decimal x,y with a newline after each pair.
TWO = ('two.json', 8415, 510,
       '51e6525e665f9c0f6dcbbbb704e69ab10c5d6e2f5f7635d03d0d2c4094fcc667',
       '4a7b5b30f312c0ed201be65f2d333b61df46a23ca3bcbef4c32c18bbb6a1b8dd')
NARROW = ('narrow.json', 8426, 450,
          '0ee03bed412a7277214e5f8bd73e4074b9b4096cac5cd0e0f8ecb9909ee694b9',
          'd94618dec807f7ec26ea3a40b847ee6f49722dd939bc8d9c79ddbc5a0eeb1f8b')


def prepare(work, example):
    name, jumps, width, digest, coords = example
    route = walks.read_route(DATA/name, digest)
    require((route.k, route.ri, route.ro) == (40, 60000000, 60032768), 'wrong ring')
    require(len(route.points) == jumps + 1, 'wrong walk length')
    require(max(x for x, y in route.points) == width, 'wrong rightmost column of points')
    print(f'Read {jumps+1:,} positions in {name}. Preparing Lucas certificates.', flush=True)
    certs = walks.lucas(route.values)
    print('Distinct certificates', len(certs), flush=True)
    for module, text in walks.sources(route, certs):
        if module == 'Crossing':
            # replay.verify makes the audit requests for every module.
            text = re.sub(r'^#(?:check|print axioms) (?:route|span)\n', '', text, flags=re.M)
        (work/(module+'.lean')).write_text(text, encoding='utf-8')
    require(walks.read_back(work, route) == coords, 'wrong walk in Lean source')
    print('Coordinate SHA-256', coords, flush=True)
    shutil.copyfile(HERE/'NearAxis.lean', work/'NearAxis.lean')
    shutil.copyfile(HERE/f'At{width}.lean', work/'Confined.lean')
    return replay.prepare(work, 'Confined', IMPORTS)


def run(work, example, sources):
    order = prepare(work, example)
    if sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    replay.verify(work, order, 'First two columns')
    _, jumps, width, _, _ = example
    print(f'PASS {jumps:,} jumps between the collars. Largest x on this walk is {width}.')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--narrow', action='store_true', help='take the walk confined to x ≤ 450')
    p.add_argument('--out', type=Path, help='keep the proof in a new directory outside the project')
    p.add_argument('--sources', action='store_true', help='stop after source readback, needs --out')
    args = p.parse_args()
    mode = NARROW if args.narrow else TWO
    if args.out:
        folder = args.out.resolve()
        require(not folder.is_relative_to(FORMAL.parent), 'save outside the source tree')
        folder.mkdir(parents=True, exist_ok=False)
        run(folder, mode, args.sources)
    elif args.sources:
        p.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-two-columns-') as tmp:
            run(Path(tmp).resolve(), mode, False)
