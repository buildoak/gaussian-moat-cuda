# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Can I use all three ways in? Check the 200 sites and both detours."""
import argparse
import csv
from pathlib import Path
import re
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parents[1]
sys.path[:0] = [str(FORMAL),str(FORMAL/'paths'),str(FORMAL/'enclosure')]
from check import MODULE, require
from verify_axis import branch_source
import replay

IMPORTS = re.compile(rf'{MODULE.pattern}|Pair|Short|Turn|Outward|Lower|Upper')


def legs():
    parts = {k:[] for k in ('out','back','R','S')}
    with (HERE/'near.csv').open(newline='',encoding='ascii') as f:
        for leg,x,y in csv.reader(f.read().splitlines()[1:]):
            parts[leg].append((int(x),int(y)))
    require(list(map(len,parts.values()))==[14,13,3,3],'wrong numbers of jumps')
    a = parts['out']
    b = parts['back']+parts['R']
    c = parts['back']+parts['S']
    require([a[0],a[-1],b[0],b[-1],c[-1]] ==
            [(78919,66888840),(78930,66888871),(78932,66888877),
             (78934,66888835),(78934,66888839)],'wrong endpoints')
    for road in [a,b,c]:
        for (x,y),(u,v) in zip(road,road[1:]):
            require(0 < (x-u)**2+(y-v)**2 <= 36,'bad jump in detour')
    return a,b,c


def run(work, sources):
    for f in (HERE/'Pair.lean',HERE/'Short.lean',HERE.parent/'shore/Turn.lean'):
        shutil.copyfile(f,work/f.name)
    data = zip(legs(),('Outward','Lower','Upper'),('go','lower','upper'),strict=True)
    for points,module,name in data:
        src = branch_source(points,module,name+'List',name,66_935_064)
        body = re.sub(r'^#(?:check|print axioms) \w+\n','',src,flags=re.M)
        (work/(module+'.lean')).write_text(body,encoding='utf-8')
    order = replay.prepare(work,'Short',IMPORTS)
    if sources:
        print('Read back the detours and prepared the proof. No Lean check requested.')
        return
    replay.verify(work,order,'The two primes and the detours')
    print('PASS Three entrances with two tickets.')
    print('For the one-ticket answer we still need separation. See Answer.lean.')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='keep the proofs in a new directory')
    parser.add_argument('--sources',action='store_true',help='stop before running Lean, requires --out')
    args = parser.parse_args()
    if args.out:
        dst = args.out.resolve()
        require(not dst.is_relative_to(FORMAL.parent),'save outside the source tree')
        dst.mkdir(parents=True,exist_ok=False)
        run(dst,args.sources)
    elif args.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-ticket-') as tmp:
            run(Path(tmp).resolve(),False)
