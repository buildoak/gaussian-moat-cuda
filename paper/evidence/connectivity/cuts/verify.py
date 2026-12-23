# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Read every supplied K36 walk. Check all landings and the component's list of starting primes."""
import csv,hashlib,struct,json,sys
from pathlib import Path
from functools import lru_cache
from collections import Counter
@lru_cache(maxsize=150000)
def isprime(n):
    assert 2**52 < n < 2**53
    d=n-1
    while d%2==0:d//=2
    for a in (2,325,9375,28178,450775,9780504,1795265022):
        x=pow(a,d,n)
        if x in (1,n-1):continue
        j=2*d
        while j<n-1:
            x=x*x%n
            if x==n-1:break
            j*=2
        else:return False
    return True
def read(s):return Path(s).read_bytes()
def filetag(n,kind):return str(n)+'.'+kind
r=80000000;o=r+15787
for kind in ['walks','starts.tsv','sites']:
    assert read(filetag(o,kind))==read(filetag(o+3,kind))
b=read(filetag(o,'walks'))
records=list(csv.DictReader(open(filetag(o,'starts.tsv')),delimiter='\t'))
seen=set(); lengths=[]; offset=0
for z in records:
    x,y,n,j,start=map(int,z.values())
    assert start==offset and start+j<=len(b) and x*x+y*y==n and r*r<=n<=(r+6)**2
    assert (x,y) not in seen and isprime(n)
    seen.add((x,y));lengths.append(j)
    for c in b[start:start+j]:
        a,h=divmod(c,13)
        dx,dy=a-6,h-6
        assert 1<=dx*dx+dy*dy<=36
        x+=dx;y+=dy
        n=x*x+y*y
        assert 0<x<y and r*r<=n<=o*o and isprime(n)
    assert (dx,dy)==(-1,5)
    assert (x,y)==(6707370,79734161) and (o-6)**2<=n<(o-5)**2
    offset+=j
assert offset==len(b)
s=read(filetag(o,'sites'));first=set();last=set();prev=None;counts=Counter()
for x,y in ((u>>32,u&0xffffffff) for u, in struct.iter_unpack('<Q',s)):
    assert prev is None or prev<(x,y)
    prev=x,y
    n=x*x+y*y
    if n>=(o-11)**2:counts[(x,y)]=n
    if n<=(r+6)**2:first.add((x,y))
    if n>=(o-6)**2:last.add((x,y))
assert seen==first and len(seen)==51 and (6707370,79734161) in last
assert len(last)==1 and len(s)==8*1035893
contacts={w:sum(n>=(r+w-6)**2 for n in counts.values()) for w in range(15782,15789)}
assert list(contacts.values())==[2,1,1,1,1,1,0]
out=dict(contacts=contacts,vertices=len(s)//8,inner_sites=len(seen),outer_sites=len(last),start_x_range=[min(seen)[0],max(seen)[0]],total_jumps=len(b),min_jumps=min(lengths),max_jumps=max(lengths),walk_sha256=hashlib.sha256(b).hexdigest(),site_sha256=hashlib.sha256(s).hexdigest())
print(json.dumps(out))
Path('checked.json').write_text(json.dumps(out,indent=2)+'\n')
