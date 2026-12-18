"""Rebuild the distance proof after the enclosure has been checked.

For a small numerical check alone, give --numbers. For a full kernel
check use --enclosure with the directory saved by ../replay.py --out.
"""
import argparse
from hashlib import sha256
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import labels
import pages

HERE = Path(__file__).resolve().parent
require = labels.q.require


def decode(w,n,bits):
    word = int(w,16)
    out = []
    for _ in range(n):
        out.append(word % (1<<bits))
        word >>= bits
    require(not word,'surplus bits')
    return out


def inspect(work, names, table, gaps):
    """Read the data back from the Lean files. Reconstruct all labels and factors."""
    raw = (work/'Prices.lean').read_text(encoding='utf-8')
    got = []
    for n,w in re.findall(r'\bread (\d+) (0x[0-9a-f]+)',raw):
        got.append([(d%2**26,d>>26) for d in decode(w,int(n),37)])
    require(got==list(table.values()),'wrong labels on paper')
    got = []
    for name in names:
        raw = (work/(name+'.lean')).read_text(encoding='utf-8')
        for x,n,w in re.findall(r'Filled prices (\d+) :=\s+fill (\d+) (0x[0-9a-f]+)',raw):
            got.append((int(x),decode(w,int(n),26)))
    require(got==list(gaps.items()),'wrong divisors on paper')


def run(work,args):
    if args.enclosure:
        prior = args.enclosure.resolve()
        for name in ['Enclosure','Atlas','Best','Result']:
            require((prior/(name+'.olean')).is_file(),'missing '+name+' in the enclosure build')
        want = (HERE.parent.parent/'lean-toolchain').read_text().strip().split(':v')[-1]
        version = subprocess.check_output(['lean','--version'],cwd=HERE,text=True).strip()
        require(f'version {want},' in version,f'expected Lean {want}, got {version}')
    rows,path = labels.q.check()
    raw = labels.trial(work,rows)
    keep,gaps = labels.from_text(rows,raw)
    costs = labels.tag(keep)
    table = labels.verify(rows,keep,path,costs)
    if args.numbers:
        print('Checked the numbers without Lean.')
        return
    for name in ['Gradient','Ledger','Trap','Erase','Ends','Cost','Race','Bound']:
        shutil.copyfile(HERE/(name+'.lean'),work/(name+'.lean'))
    names = labels.print_book(work,rows,gaps,table)
    inspect(work,names,table,gaps)
    order = ['Gradient','Ledger','Prices','Trap',*names,'AllPages','Erase','Ends','Cost','Race','Bound']
    require({f.stem for f in work.glob('*.lean')}==set(order),'different modules')
    print('Proposed divisors',sha256(raw).hexdigest())
    print('Modules',len(order))
    if args.sources:
        print('Prepared and read back the sources without Lean.')
    else:
        pages.verify(work,prior,order)


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='keep files in a new directory')
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--enclosure',type=Path,help='directory of your completed enclosure proof')
    mode.add_argument('--numbers',action='store_true',help='just check the arithmetic')
    mode.add_argument('--sources',action='store_true',help='write sources without checking in Lean')
    args = parser.parse_args()
    if args.out:
        dst = args.out.resolve()
        dst.mkdir(parents=True,exist_ok=False)
        run(dst,args)
    elif args.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-price-') as tmp:
            run(Path(tmp).resolve(),args)
