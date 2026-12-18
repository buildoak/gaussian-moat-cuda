# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Would the whole crossing also get 47 jumps longer?

Write three prices on every available dot and check the lower bounds
and the two obligatory visits. Independent rows can be checked concurrently.
Use a C++17 compiler with 128-bit integers and Lean 4.22.0.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import shutil
import tempfile

import survey
import generate
from check import MODULE, require
import replay

FIXED = ['Gradient40','Book40','Lower40','Controls40','Tickets40']
IMPORTS = re.compile(rf"{MODULE.pattern}|ThreeSheets|Rows\d{{5}}|Fares|{'|'.join(FIXED)}")


def prepare(work,data):
    for name in FIXED:
        src = survey.HERE/(name+'.lean')
        shutil.copyfile(src,work/src.name)
    generate.emit(work,data)
    return replay.prepare(work,'Fares',IMPORTS)


def verify(work,order,jobs):
    if jobs==1:
        replay.verify(work,order,'The three price lists')
    else:
        # Every block reads the price table. None reads another block.
        # Do not import the final theorem until every worker has succeeded.
        tables,blocks = [],[]
        for src,names in order[:-1]:
            if src.stem.startswith('Rows'):
                require(src.read_text(encoding='utf-8').splitlines()[0]=='import ThreeSheets',
                        'unexpected imports')
                blocks.append((src,names))
            else:
                tables.append((src,names))
        require(order[-1][0].stem=='Fares' and len(blocks)==513,'unexpected modules')
        replay.verify(work,tables,'Three sheets')
        with ThreadPoolExecutor(max_workers=jobs) as pool:
            runs = [pool.submit(replay.verify,work,blocks[j::jobs],f'Part {j+1}')
                    for j in range(min(jobs,len(blocks)))]
            for run in runs:
                run.result()
        replay.verify(work,order[-1:],'All three lower bounds')
    print('PASS 8,426 with a limit of 450, 8,415 with 518, 8,423 with 518 and Z erased.')
    print('PASS A at 2,666 and B at 2,700 or 2,708 on every fastest crossing in the last two drawings.')
    print('These are lower bounds and necessary conditions. See the separate walks for attainability.')


def run(work,args):
    data = survey.propose(survey.divisors(work,args.trial))
    if args.numbers:
        print('Search results only. No Lean proof checked.')
        return
    order = prepare(work,data)
    del data
    if args.sources:
        print('Proof inputs prepared. No Lean proof checked.')
        return
    verify(work,order,args.jobs)


if __name__=='__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,help='keep the data in a new directory outside the repository')
    p.add_argument('--jobs',type=int,default=1,help='maximum simultaneous row checks')
    p.add_argument('--trial',action='store_true',help='use trial division instead of the sieve')
    mode = p.add_mutually_exclusive_group()
    mode.add_argument('--sources',action='store_true',help='prepare the Lean files only, requires --out')
    mode.add_argument('--numbers',action='store_true',help='stop after the three searches')
    arg = p.parse_args()
    if arg.jobs<=0 or (arg.sources and not arg.out):
        p.error('--jobs must be positive and --sources needs --out')
    if arg.out:
        out = arg.out.resolve()
        require(not out.is_relative_to(survey.FORMAL.parent),'save outside the source tree')
        out.mkdir(exist_ok=False,parents=True)
        run(out,arg)
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-fares-') as name:
            run(Path(name).resolve(),arg)
