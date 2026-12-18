# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check all three minimum lengths and count the possibilities in between.

Make one copy of the prices and one copy of the shared Lean library.
The two witnesses from crossing.py have the same module names when
built separately. Give the narrow walk its own names here.
"""
import argparse
from pathlib import Path
import re
import shutil
import sys
import tempfile

import run as fares
from run import survey, replay, require

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import counter
import crossing

EXTRA = ('Half', 'FortyTwo', 'Splice', 'Inventory', 'Product', 'Change',
         'Reunion', 'Fork', 'Eight', 'Three')
ROUTE = r'Shared|Piece\d+|Crossing|Confined'
IMPORTS = re.compile(rf"{fares.IMPORTS.pattern}|{crossing.IMPORTS.pattern}|"
                     rf"Narrow(?:{ROUTE})|{counter.MODULES}|{'|'.join(EXTRA)}")


def route(work, small):
    """One of the two original walks, including coordinate readback."""
    with tempfile.TemporaryDirectory(prefix='walk-', dir=work) as d:
        src = Path(d)
        crossing.prepare(src, crossing.NARROW if small else crossing.TWO)
        for path in sorted(src.glob('*.lean')):
            dest = work / path.name
            if path.stem == 'NearAxis':
                if dest.exists():
                    require(dest.read_bytes() == path.read_bytes(), 'different geometry')
                else:
                    shutil.copyfile(path, dest)
                continue
            require(re.fullmatch(ROUTE, path.stem), 'unexpected module')
            if not small:
                shutil.copyfile(path, dest)
                continue
            body = path.read_text(encoding='utf-8')
            text = re.sub(rf'^import ({ROUTE})$', r'import Narrow\1', body, flags=re.M)
            text = text.replace('TileOp.PaperRoute', 'TileOp.NarrowRoute')
            original = text.replace('import Narrow', 'import ').replace(
                'TileOp.NarrowRoute', 'TileOp.PaperRoute')
            require(original == body, 'changes other than module or namespace')
            (work / ('Narrow'+path.name)).write_text(text, encoding='utf-8')


def combine(work):
    for name in EXTRA:
        shutil.copyfile(HERE / (name+'.lean'), work / (name+'.lean'))
    return replay.prepare(work, 'Three', IMPORTS)


def full(work, args):
    print('The prices alone', flush=True)
    prices = fares.prepare(work, survey.propose(survey.divisors(work, args.trial)))
    print('The walks separately', flush=True)
    route(work, True)
    route(work, False)
    counter.generate(work)
    print('The three races together', flush=True)
    all_modules = combine(work)
    if args.sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    # The price proof only imports its own dependencies. Finish that part
    # first so that independent blocks of rows can be checked in parallel.
    fares.verify(work, prices, args.jobs)
    done = {src for src, _ in prices}
    tail = [(src, names) for src, names in all_modules if src not in done]
    require(len(prices)+len(tail) == len(all_modules), 'extra price proof')
    replay.verify(work, tail, 'Routes, counts and first meetings')
    print('PASS Minimum of 8,426 jumps at width 450.')
    print('PASS At width 518 the minimum changes from 8,415 to 8,423.')
    print('PASS Fastest walks in ratio 606 to 25. First reunions in ratio 1 to 4 to 48 to 48.')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out', type=Path, help='keep the proof in a new directory')
    p.add_argument('--jobs', type=int, default=1, help='parallel workers for the prices')
    p.add_argument('--trial', action='store_true', help='use trial division to propose the divisors')
    p.add_argument('--sources', action='store_true', help='stop after source readback, requires --out')
    args = p.parse_args()
    if args.jobs <= 0 or (args.sources and not args.out):
        p.error('--jobs must be positive and --sources needs --out')
    if args.out:
        folder = args.out.resolve()
        require(not folder.is_relative_to(survey.FORMAL.parent), 'save outside the source tree')
        folder.mkdir(parents=True, exist_ok=False)
        full(folder, args)
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-reunions-') as tmp:
            full(Path(tmp).resolve(), args)
