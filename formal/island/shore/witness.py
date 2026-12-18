"""Propose and independently check one reason for each omission.

We do not store the millions of divisors in the repository. Trial
division proposes them. The height on the axis has different rules.
"""
from hashlib import sha256
from math import isqrt
from pathlib import Path
import os
import subprocess
import sys

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parents[1]
CUT = FORMAL.parent/'verification/island/island.cut'
DIGEST = '57a96cb69818be2548144b3b4622de814bc79b08cc9ea4db8128d33bbb75d5e3'
MAP = 'cd19bf97d09680d377c71fe885a7d070d942f8b832d9620e39eaadbe2c6fbfec'
ANSWERS = '71827d5ec700f4bbf4643384cc5965a695e751372c8ba1ed1335cea80d24830f'

sys.path.insert(0,str(FORMAL))
from check import require


def build(work,stem,source):
    target = work/stem
    subprocess.run([os.environ.get('CXX','c++'),'-O3','-std=c++17',str(source),'-o',str(target)],
                   check=True)
    return str(target)


def picture(work):
    require(sha256(CUT.read_bytes()).hexdigest()==DIGEST,'different island file')
    propose = build(work,'propose',HERE/'propose.cpp')
    with (work/'map.txt').open('xb') as f:
        subprocess.run([propose,str(CUT)],stdout=f,check=True)
    require(sha256((work/'map.txt').read_bytes()).hexdigest()==MAP,'changed drawing')


def drawing(work):
    def spans(s):
        return list(zip(s[::2],s[1::2],strict=True))

    with (work/'map.txt').open('rb') as f:
        for index,line in enumerate(f):
            v = list(map(int,line.split()))
            x,n = v[:2]
            m = v[2+2*n]
            require(x==index and n>=0 and m>=0 and len(v)==3+2*(n+m),'wrong drawing')
            yield x,spans(v[2:2+2*n]),spans(v[3+2*n:])


def gaps(a,b):
    """Intervals in the second column outside the first. Require A ⊆ B."""
    i = 0
    last = -1
    for lo,hi in b:
        require(last+1<lo<=hi<2**26,'landing column')
        last = hi
        while i<len(a) and a[i][0]<=hi:
            u,v = a[i]
            require(lo<=u<=v<=hi,'takeoff column')
            if lo<u:
                yield lo,u-1
            lo = v+1
            i += 1
        if lo<=hi:
            yield lo,hi
    require(i==len(a),'takeoff interval outside land')


def divide(work):
    factors = build(work,'factors',FORMAL/'enclosure/price/factors.cpp')
    n = m = area = margin = size = on_axis = 0
    with (work/'request.txt').open('x',encoding='ascii') as out:
        for x,a,b in drawing(work):
            n += len(a)
            m += len(b)
            area += sum(v-u+1 for u,v in a)
            for u,v in gaps(a,b):
                margin += v-u+1
                if x:
                    require(v-u<=4096,'unexpected gap size')
                    out.write(f'{x} {u} {v}\n')
                else:
                    on_axis += v-u+1
            size += 1
    print(f'{size:,} columns, {n:,} and {m:,} intervals, '
          f'{area:,} green sites and {margin:,} others.',flush=True)
    require((size,n,m,area,margin,on_axis)==(107871,935932,937421,5387259419,17004997,12),
            'unexpected number of intervals or sites')
    with (work/'request.txt').open('rb') as src, (work/'answers.txt').open('xb') as dst:
        subprocess.run([factors],stdin=src,stdout=dst,check=True)
    require(sha256((work/'answers.txt').read_bytes()).hexdigest()==ANSWERS,'changed divisor stream')


def axis(y):
    if y%4!=3:
        return 0
    for d in range(3,isqrt(y)+1,2):
        if y%d==0:
            return d
    raise ValueError('possible landing on the axis')


def rows(work):
    """Read back and check all proposed factors before generating any proofs."""
    with (work/'answers.txt').open('rb') as answers:
        for x,a,b in drawing(work):
            ds = []
            for lo,hi in gaps(a,b):
                if x==0:
                    ds.extend(axis(y) for y in range(lo,hi+1))
                    continue
                for y,d in zip(range(lo,hi+1),map(int,answers.readline().split()),strict=True):
                    n = x*x+y*y
                    require(1<d<n and n%d==0,'missing or incorrect divisor')
                    ds.append(d)
            yield x,a,b,ds
        require(not answers.read(1),'unused answers')
