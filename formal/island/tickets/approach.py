# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""From the start of the 62,636-prime crossing to P in Figure 28."""
import argparse
from hashlib import sha256
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parents[1]
sys.path[:0] = [str(FORMAL),str(FORMAL/'enclosure')]
from check import MODULE, require
from paths import verify as walks
import replay

COORDS = '1bbc26efcf5a24c1baa439d0742afc97c847e61e1162814f65cf8eaceeb7769c'
IMPORTS = re.compile(rf'{MODULE.pattern}|Shared|Piece\d+|Crossing')


def search(work):
    finder = work/'find'
    subprocess.run([os.environ.get('CXX','c++'),'-std=c++17','-O3',str(HERE/'find.cpp'),
                    '-o',str(finder)],check=True)
    raw = subprocess.check_output([str(finder)])
    require(sha256(raw).hexdigest()==COORDS,'different walk to P')
    (work/'to-p.csv').write_bytes(raw)
    ps = [tuple(map(int,row.split(b','))) for row in raw.splitlines()]
    require(ps[0]==(40589,66869520) and ps[-1]==(78919,66888840),'endpoints')
    require(len(ps)==len(set(ps))==51697,'expected a simple path of 51,696 jumps')
    route = walks.Route(36,66869528,66935064,ps)
    for (x,y),(a,b) in zip(ps,ps[1:]):
        require(0 < (x-a)**2+(y-b)**2 <= 36,'bad jump')
    require(all(route.ri**2 <= n <= route.ro**2 for n in route.values),'outside the ring')
    print('Read 51,697 positions, SHA-256',COORDS,flush=True)
    return route


def prepare(work):
    route = search(work)
    print('Preparing Lucas certificates.',flush=True)
    certs = walks.lucas(route.values)
    print('Distinct certificates',len(certs),flush=True)
    for name,text in walks.sources(route,certs):
        if name=='Crossing':
            # Use the library's usual walk proofs. Stop before the corollary
            # about the outer collar. P is nowhere near the outer circle.
            text,sep,_ = text.partition('theorem span :')
            require(sep,'missing walk statement')
            text += '\nend TileOp.PaperRoute\n'
        (work/(name+'.lean')).write_text(text,encoding='utf-8')
    require(walks.read_back(work,route)==COORDS,'wrong walk in Lean source')
    return replay.prepare(work,'Crossing',IMPORTS)


def run(work,sources):
    order = prepare(work)
    if sources:
        print('Generated sources only. No Lean proof checked.')
        return
    replay.verify(work,order,'The road to P')
    print('PASS 51,696 jumps from (40589,66869520) to (78919,66888840).')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='keep the walk and proofs in a new directory')
    parser.add_argument('--sources',action='store_true',help='stop after reading back the sources')
    args = parser.parse_args()
    if args.out:
        dst = args.out.resolve()
        require(not dst.is_relative_to(FORMAL.parent),'save outside the source tree')
        dst.mkdir(parents=True,exist_ok=False)
        run(dst,args.sources)
    elif args.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-to-p-') as tmp:
            run(Path(tmp).resolve(),False)
