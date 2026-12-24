"""Small standalone check of the seven counted primes, all escape jumps and a detour."""
from collections import defaultdict, deque
from functools import lru_cache
from pathlib import Path
from itertools import product
import csv, sys

if not __debug__:raise SystemExit('Run with assertions enabled.')
d=Path(sys.argv[1])
with (d/'last.csv').open() as f:
    groups=defaultdict(set)
    owned=defaultdict(set)
    for r in csv.DictReader(f):
        j=int(r['depth'])
        p=int(r['x']),int(r['y'])
        groups[j].add(p)
        if r['owned']=='1':owned[j].add(p)
A=5419252,23373703
B=5419257,23373682
X=5419264
assert A in owned[14] and B in owned[12] and len(owned[14])==7
points=set().union(*groups.values())
def norm(p):return p[0]**2+p[1]**2
@lru_cache(None)
def gaussian(p):
    x,y=p
    n=norm(p)
    assert 0<x<y and 10**14<n<10**15
    if n%4!=1:return False
    # Use the same 64-bit bases as verification/include/independent_moat.hpp.
    odd=n-1
    while not odd%2:odd//=2
    for b in (2,325,9375,28178,450775,9780504,1795265022):
        u=pow(b,odd,n)
        if u==1:continue
        degree=odd
        while degree<n-1 and u!=n-1:
            u=(u*u)%n
            degree*=2
        if degree==n-1:return False
    return True
steps={p for p in product(range(-5,6),repeat=2) if 0<norm(p)<=34}
assert len(steps)==108
def neighbours(p):
    return {(p[0]+a,p[1]+b) for a,b in steps}
walk=[]
for line in (d/'gates.log').read_text().splitlines():
    if not line.startswith('WALK '):continue
    i,x,y,s=map(int,line.split()[1:])
    assert i==len(walk) and s==norm((x,y)) and (x,y) in points
    if walk:assert (x,y) in neighbours(walk[-1])
    walk.append((x,y))
assert len(walk)==len(set(walk))==13 and walk[0]==A and walk[-1]==B
assert max(x for x,y in walk)==X+13 and all(map(gaussian,points))
records=defaultdict(dict)
with (d/'gates.csv').open() as f:
    for row in csv.DictReader(f):
        p=int(row['x']),int(row['y'])
        k=int(row['omitted_x']),int(row['omitted_y'])
        assert p not in records[k] and norm(p)==int(row['norm'])
        records[k][p]=row['role'],int(row['factor'])
assert set(records)=={walk[i] for i in (3,4,7)}
def flood(start,allowed,limit):
    dist={start:0}
    todo=deque([start])
    while todo:
        p=todo.popleft()
        if dist[p]==limit:continue
        for q in neighbours(p):
            if q not in dist and allowed(q):
                dist[q]=dist[p]+1
                todo.append(q)
    return dist
last=set()
for i,n in zip((3,4,7),(7,8,57)):
    k=walk[i]
    data=records[k]
    inside={p for p in data if data[p][0]=='inside'}
    assert len(inside)==n and last<inside<=points and B not in inside
    if n==7:assert inside==owned[14]
    if n==8:assert inside==groups[14]
    assert set(flood(A,inside.__contains__,n))==inside
    targets=set().union(*(neighbours(p) for p in inside))
    assert targets==set(data) and k in targets-inside
    assert data[k]==('omitted',0) and gaussian(k)
    for p in inside:assert data[p]==('inside',0) and gaussian(p)
    for p in targets-inside-{k}:
        role,f=data[p]
        assert role=='composite' and 1<f<norm(p) and norm(p)%f==0 and not gaussian(p)
    assert set(flood(A,lambda q:q!=k and gaussian(q),n))==inside
    print('UNIQUE_EXIT',n,k,len(data)-n-1,'composite targets')
    last=inside
# Search through the length of the witness. This search uses no list of allowed points.
dist=flood(A,gaussian,12)
print('SHORTEST',dist[B],'jumps','FARTHEST_REQUIRED_X',walk[7][0])
assert dist[B]==12
print('LOCAL_PASS')
