"""Two books of prices, one supply of composite witnesses.

The ordinary trial division and breadth-first searches here only suggest
numbers. Lean can check the inequalities even if these algorithms are wrong.
"""
from hashlib import sha256
from pathlib import Path
import os
import subprocess
import sys

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parents[1]
sys.path.insert(0, str(FORMAL/'splice'))
import verify_splice as splice
from check import require

START = 80000006**2
FINISH = 80015781**2
MOVES = [(i,j) for i in range(-6,7) for j in range(-6,7) if 0<i*i+j*j<=36]

# Regression checks for these particular drawings. The kernel needs
# none of these counts, or even that the marks are prime.
WITNESSES = '44131e95cadf732682e46ca11210fdb54a42b20e55e667ca187f8041fcbd45bd'
STATISTICS = {10332: (374870,739399), 9756: (377166,744007)}


def drawing(tiles):
    """Union of the full halos, including the bits beyond the two circles."""
    rows = {}
    for i,j in tiles:
        for x in range(256*i-6,256*i+263):
            rows.setdefault(x,[]).append((256*j-6,256*j+262))
    for x,raw in rows.items():
        group = rows[x] = []
        for low,high in sorted(raw):
            if group and low<=group[-1][1]+1:
                group[-1] = group[-1][0],max(group[-1][1],high)
            else:
                group.append((low,high))
    xs = sorted(rows)
    require(xs == list(range(xs[0],xs[-1]+1)), 'unexpected gap between columns')
    return {x:rows[x] for x in xs}


def intervals(rows):
    for x,col in rows.items():
        for a,b in col:
            for start in range(a,b+1,4096):
                yield x,start,min(b,start+4095)


def divisors(work,rows):
    exe = work/'factors'
    source = FORMAL/'enclosure/price/factors.cpp'
    subprocess.run([os.environ.get('CXX','c++'),'-std=c++17','-O3',str(source),'-o',str(exe)],
                   check=True)
    spec = ''.join(f'{x} {a} {b}\n' for x,a,b in intervals(rows))
    return subprocess.check_output([str(exe)],input=spec.encode())


def prepare(land,raw):
    gaps = {x:[] for x in land}
    keep = set()
    for (x,a,b),line in zip(intervals(land),raw.splitlines(),strict=True):
        for y,d in zip(range(a,b+1),map(int,line.split()),strict=True):
            if d==0:
                keep.add((x,y))
            else:
                n = x*x+y*y
                require(1<d<n and n%d==0,'incorrect factor')
                gaps[x].append(d)
    return keep,gaps


def price(records,keep,goal):
    """We need no labels above the claimed minimum, even off the start component."""
    queue = [p for p in keep if splice.norm(p)<=START]
    cost = dict.fromkeys(queue,0)
    nstart = len(queue)
    for x,y in queue:
        n = cost[x,y]+1
        if n>=goal:
            continue
        for i,j in MOVES:
            z = x+i,y+j
            if z in keep and z not in cost:
                queue.append(z)
                cost[z] = n
    book = {x:[] for x in records}
    ends = 0
    edge_count = 0
    for p in sorted(keep):
        x,y = p
        value = cost.get(p,goal)
        if splice.norm(p)>=FINISH:
            require(value==goal,'reached a finish early')
            ends += 1
        book[x].append((y,value))
        for i,j in MOVES:
            if i<0 or (i==0 and j<0):
                continue
            q = x+i,y+j
            if q in keep:
                require(abs(cost.get(q,goal)-value)<=1,'the two prices differ by too much')
                edge_count += 1
    marks = [cost.get(p,goal) for p in [splice.X,splice.Y]]
    print(f'{len(keep):,} marks, {edge_count:,} pairs, {nstart:,} starts, {ends:,} finishes, '
          f'X and Y {marks}.',flush=True)
    require((len(keep),edge_count)==STATISTICS[goal],'unexpected numbers of marks or pairs')
    require((nstart,ends)==(4280,1053),'unexpected numbers of starts or finishes')
    require(marks==[8154,goal-1425],'wrong labels at the meetings')
    return book


def drawings():
    tiles = splice.chain()
    one,two = drawing(tiles),drawing([splice.EXTRA]+tiles)
    require(list(one)==list(two),'different horizontal extents')
    for land,n in [(one,10698158),(two,10763694)]:
        size = sum(b-a+1 for col in land.values() for a,b in col)
        print(f'{len(land):,} columns covering {size:,} sites before clipping.',flush=True)
        require((len(land),size)==(5133,n),'unexpected area')
    return one,two


def books(one,two,raw):
    digest = sha256(raw).hexdigest()
    print('Proposed divisors',digest,flush=True)
    require(digest==WITNESSES,'divisor stream changed')
    keep,gaps = prepare(two,raw)
    blanks = [len(col) for col in gaps.values()]
    require((sum(blanks),max(blanks))==(10386528,5558),'unexpected number of omissions')
    print(f'{sum(blanks):,} proper divisors. '
          f'The longest column has {max(blanks):,} blanks.',flush=True)
    old = {(x,y) for x,y in keep if any(a<=y<=b for a,b in one[x])}
    return price(one,old,10332),price(two,keep,9756),gaps
