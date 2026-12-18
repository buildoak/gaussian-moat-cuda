# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the narrow walk, the compulsory jumps and the first positive scan.

One proof imports both the upper and lower bounds on x. All Lean sources,
including the frontier and the tile geometry, are compiled in one new directory.
Use --last for just Corollary 4.11 and the example at radii 41 and 53.
"""
import argparse
from pathlib import Path
import re
import shutil
import tempfile

import crossing
import fence
from check import require
import replay

HERE = Path(__file__).resolve().parent
END = ('Columns', 'LastColumn')
FIXED = END + ('ThinBand', 'Fence', 'Tight', 'TwoColumns', 'Erased', 'OneFurther')
IMPORTS = re.compile(rf"{crossing.IMPORTS.pattern}|ThinData|{'|'.join(FIXED)}")


def run(work, sources, last):
    if last:
        fixed, root, modules = END, 'LastColumn', IMPORTS
    else:
        import step49
        print('The narrow walk alone', flush=True)
        crossing.prepare(work, crossing.NARROW)
        print('The walk, the compulsory jumps and the scan together', flush=True)
        fence.generate(work)
        step49.generate(work)
        fixed, root = FIXED, 'OneFurther'
        modules = re.compile(rf'{IMPORTS.pattern}|{step49.MODULES}')
    for name in fixed:
        shutil.copyfile(HERE/(name+'.lean'), work/(name+'.lean'))
    order = replay.prepare(work, root, modules)
    if sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    replay.verify(work, order, 'Last column' if last else 'Two columns')
    print('PASS Corollary 4.11 and the negative after seven of eight columns.')
    if last:
        return
    print('PASS The least possible upper bound on x is 450.')
    print('PASS Every checked walk across with x ≤ 450 uses P, Z, Q in order.')
    print('PASS With exact reports the first positive scan is after two columns.')
    print('PASS Without Z, the least bound on x is 497. From P to Q the least cost in jumps is 49.')
    print('PASS All 307,200 shortest detours fit the screen exactly. One walk per pixel.')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--last', action='store_true', help='only check Corollary 4.11 and seven of eight')
    p.add_argument('--out', type=Path, help='keep the proof in a new directory outside the project')
    p.add_argument('--sources', action='store_true', help='stop after source readback, needs --out')
    args = p.parse_args()
    if args.out:
        folder = args.out.resolve()
        require(not folder.is_relative_to(crossing.FORMAL.parent), 'save outside the source tree')
        folder.mkdir(parents=True, exist_ok=False)
        run(folder, args.sources, args.last)
    elif args.sources:
        p.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-two-columns-') as tmp:
            run(Path(tmp).resolve(), False, args.last)
