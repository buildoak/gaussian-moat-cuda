# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Ask Lean how many letters to expect. No primes and no GPU, even in the big ring."""
import argparse
import csv
from math import isqrt
from pathlib import Path
import re
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
RUNS = FORMAL.parent / 'paper/evidence/runs.csv'
sys.path.insert(0, str(FORMAL/'enclosure'))
import replay
from replay import require

CORE = ['Disk', 'Corners', 'Circle', 'Chunks', 'Early', 'Twelve']
ALLOWED = re.compile(replay.MODULE.pattern+'|'+'|'.join(CORE)+r'|Count[0-9]+|Ledger')
BLOCK = 4096
CAPACITY = 200000
BIG = (855000001, 855262145)
A = 'namespace TileOp.Grid.Corners'
B = 'end TileOp.Grid.Corners'
HEADER = [A, 'set_option Elab.async false', 'set_option maxHeartbeats 20000000',
          'set_option maxRecDepth 32768', '']


def line(s):
    return ' '.join(map(str, s))


def limits(r, R, S):
    return (r*r-1)//(S*S), (R*R)//(S*S)


def slices(r, R, side, target):
    """Suggest the longest sequence of whole columns that fits in each batch."""
    t, u = limits(r, R, side)
    done = 0
    start = 0
    for i in range(isqrt(u//2)+1):
        top = isqrt(u-i*i)
        if i < isqrt(t//2):
            bottom = isqrt(t-(i+1)**2)
        else:
            bottom = i - int(i > isqrt(t//2))
        h = top+1-bottom
        require(0 < h <= target, 'unexpected tower height')
        if done+h > start+target:
            yield i, done
            start = done
        done += h


def plan(mode):
    grids, early = {}, []
    if mode != 'small':
        with RUNS.open(encoding='utf-8', newline='') as inp:
            rows = list(csv.DictReader(inp))
        require(len(rows) == 38 and len({r['id'] for r in rows}) == 38, 'ledger rows')
        for row in rows:
            r, R, jobs, c, used, made = [int(row[k]) for k in
                ['r_inner','r_outer','active','columns_ingested','ingested','produced']]
            key = r, R, 256
            same = jobs, isqrt(limits(*key)[1]//2)+1
            require(grids.setdefault(key, same) == same, 'two sizes for the same grid')
            if row['early_exit'] == '1':
                require(0 < c < same[1] and used <= made < jobs, 'invalid stop')
                early.append((int(row['k_sq']),key,c,used,made))
            else:
                require((used, made, c) == (jobs, jobs, same[1]), 'full scan')
        require(len(grids)==25 and sorted(e[0] for e in early)==[26,32,34,36,40], 'cohort')
        if mode != 'all':
            keep = {row[1] for row in early}
            if mode == 'paper':
                keep.add((*BIG,256))
            grids = {k:v for k,v in grids.items() if k in keep}
    grids[35,47,5] = 28,7
    return dict(sorted(grids.items())), sorted(early)


class Proof:
    """Each visit proposes a total. Circle.summed redoes the count by a different walk."""
    def __init__(self, work):
        self.work = work
        self.pages = []
        self.seen = {}
        self.lines = []
        self.blocks = 0

    def put(self, t, stop):
        if (t,stop) in self.seen:
            return self.seen[t,stop]
        require(0 < stop <= isqrt(t//2)+1, 'bad disk prefix')
        tag = 'u'+str(len(self.seen))
        pieces = []
        for lo in range(0,stop,BLOCK):
            hi = min(lo+BLOCK, stop)
            y = isqrt(t-(hi-1)**2)
            total = sum(isqrt(t-i*i)+1-i for i in range(lo,hi))
            pieces.append((lo,hi,total,y))

        def join(out, terms, root):
            if len(terms)==1:
                return terms[0]
            half = len(terms)//2
            lo, mid, p, f = join(out,terms[:half],root+'l')
            cut, hi, q, g = join(out,terms[half:],root+'r')
            require(cut == mid, 'dropped column')
            out.append(f'theorem {root} : Total {t} {lo} {hi} {p+q} := combine {f} {g}')
            return lo,hi,p+q,root

        parts = []
        for first in range(0,len(pieces),48):
            page = 'Count'+str(len(self.pages))
            self.pages.append(page)
            entries = []
            out = ['import Circle', '', *HEADER]
            for lo,hi,n,y in pieces[first:first+48]:
                name = 'portion'+str(self.blocks)
                self.blocks += 1
                out += [f'theorem {name} : Total {t} {lo} {hi} {n} :=',
                        f'  summed {t} {lo} {hi} {y} {n} (by decide +kernel)']
                entries.append((lo,hi,n,name))
            parts.append(join(out,entries,'part'+str(len(self.pages))+'x'))
            content = '\n'.join([*out,'',B,''])
            p = self.work/(page+'.lean')
            p.write_text(content,encoding='utf-8')
            back = re.findall(r'^  summed (\d+) (\d+) (\d+) (\d+) (\d+) ',p.read_text(),re.M)
            require([tuple(map(int,k)) for k in back] ==
                    [(t,a,b,y,n) for a,b,n,y in pieces[first:first+48]],'disk readback')

        lo,hi,n,root = join(self.lines,parts,tag+'x')
        require(lo == 0 and hi == stop,'bad extent')
        self.seen[t,stop] = n,root
        return n,root

    def disk(self,t):
        end = isqrt(t//2)+1
        n,key = self.put(t,end)
        name = f'disk{t}'
        item = f'theorem {name} : disk {t} = {n} := finish {key} (by decide +kernel)'
        if item not in self.lines:
            self.lines.append(item)
        return n,name

    def full(self,i,key,jobs,cols):
        a,b = limits(*key)
        l,h = isqrt(a//2), isqrt(b//2)
        x,left = self.disk(a)
        y,right = self.disk(b)
        result = y-x+isqrt(a)+1+h-l
        require((jobs,cols) == (result,h+1),'wrong grid size')
        print(f'{key}   {y:,} - {x:,} + {isqrt(a)+1:,} + {h-l:,} = {jobs:,}',flush=True)
        r = line(key)
        self.lines += [
            f'theorem grid{i} : jobCount {r} = {jobs} ∧ columnCount {line(key[1:])} = {cols} :=',
            f'  grid {r} {x} {y} {isqrt(a)} {l} {h} {jobs} {left} {right} (by decide +kernel)']

    def prefix(self,key,k):
        r = line(key)
        a,b = limits(*key)
        if k==0:
            return 0,f'(show firstId {r} 0 = 0 from rfl)'
        require(k <= isqrt(a//2),'expected a prefix before the inner diagonal')
        x,left = self.put(a,k+1)
        y,right = self.put(b,k)
        jobs = y+isqrt(a)+1-x
        nm = 'prefix'+str(key[0])+'at'+str(k)
        sig = f'theorem {nm} : firstId {r} {k} = {jobs} :='
        if sig not in self.lines:
            self.lines += [sig,
                f'  at_column {r} {x} {y} {isqrt(a)} {isqrt(a//2)} {k} {jobs} {left} {right} (by decide +kernel)']
        return jobs,nm

    def batches(self,k,key,read,expected,sent):
        i,start = 0,0
        r = line(key)
        used,ans = self.prefix(key,read)
        require(used == expected, 'ingested count')
        for j,stop in slices(*key,CAPACITY):
            m,first = self.prefix(key,i)
            n,last = self.prefix(key,j)
            _,extra = self.prefix(key,j+1)
            require((m,n)==(start,stop),'batch boundaries')
            name = f'batch{k}at{i}'
            self.lines += [
                f'theorem {name} : Batch {r} {CAPACITY} {i} {start} {j} {stop} :=',
                f'  take_batch {first} {last} {extra} (by decide +kernel)']
            if read <= j:
                require(stop == sent,'produced count')
                self.lines += [
                    f'theorem early{k} : firstId {r} {read} = {used} ∧ firstId {r} {j} = {stop} ∧',
                    f'    {i} < {read} ∧ {read} ≤ {j} ∧ {used} ≤ {stop} :=',
                    f'  stop_at {name} {ans} (by decide +kernel)']
                print(f'K{k}   read {used:,} in {read:,} columns, made {stop:,} in {j:,}',flush=True)
                return
            i,start = j,stop
        raise ValueError('stop outside the early batches')


def run(work,mode,sources):
    for stem in CORE:
        shutil.copyfile(HERE/(stem+'.lean'),work/(stem+'.lean'))
    grids,early = plan(mode)
    proof = Proof(work)
    for i,(k,(n,c)) in enumerate(grids.items()):
        proof.full(i,k,n,c)
    for row in early:
        proof.batches(*row)
    top = ['import '+s for s in ('Chunks','Early','Twelve',*proof.pages)]
    text = '\n'.join([*top,'',*HEADER,*proof.lines,'',B,''])
    result = work/'Ledger.lean'
    result.write_text(text,encoding='utf-8')
    data = result.read_text(encoding='utf-8')
    expect = re.findall(r'theorem grid\d+ : jobCount (\d+) (\d+) (\d+) = (\d+) ∧ columnCount (\d+) (\d+) = (\d+)', data)
    require([tuple(map(int,row)) for row in expect] ==
            [(r,R,S,n,R,S,c) for (r,R,S),(n,c) in grids.items()],'grid readback')
    stops = re.findall(r'theorem early(\d+) : firstId (\d+) (\d+) (\d+) (\d+) = (\d+) ∧ firstId \d+ \d+ \d+ \d+ = (\d+) ',data)
    require([tuple(map(int,row)) for row in stops] ==
            [(k,*key,c,n,m) for k,key,c,n,m in early],'stopping column readback')
    order = replay.prepare(work, 'Ledger', ALLOWED)
    if sources:
        print('Prepared source only. No Lean proof checked.')
        return
    replay.verify(work,order,'Counting the jobs')
    if not early:
        print('PASS Both small rings and the first 259 tiles.')
    else:
        print(f'PASS {len(grids)} grid sizes and {len(early)} early stops, including every intervening batch.')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument('--small',action='store_const',dest='mode',const='small',help='the two small rings and the first 259 tiles')
    modes.add_argument('--timing',action='store_const',dest='mode',const='timing',help='also the five matched cases')
    modes.add_argument('--all',action='store_const',dest='mode',const='all',help='all 25 geometries in runs.csv')
    parser.set_defaults(mode='paper')
    parser.add_argument('--out',type=Path,help='new directory outside the repository')
    parser.add_argument('--sources',action='store_true',help='keep sources only, needs --out')
    args=parser.parse_args()
    if args.out:
        dest=args.out.resolve()
        replay.require(not dest.is_relative_to(FORMAL.parent),'save outside the repository')
        dest.mkdir(exist_ok=False,parents=True)
        run(dest,args.mode,args.sources)
    elif args.sources:
        parser.error('--sources requires --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-corners-') as tmp:
            run(Path(tmp).resolve(),args.mode,False)
