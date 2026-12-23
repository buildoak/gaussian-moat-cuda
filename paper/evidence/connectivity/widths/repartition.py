"""Check the change of every group-size histogram after shifting the cuts."""
from pathlib import Path
from collections import defaultdict,Counter
import math
from table import table
import sys
assert __debug__
a,b=map(Path,sys.argv[1:])
def changes(folder):
    net=defaultdict(Counter)
    for w,s,t,n in table(folder,'merges'):
        assert s<=t and n>0
        net[w][s]-=n
        net[w][t]-=n
        net[w][s+t]+=n
    return net
def borders(m,stride):
    n=m//stride
    return {i*m//n for i in range(1,n)}
m=math.isqrt(80008192**2//2)+1
left,right=(borders(m,stride) for stride in (8192,4095))
print('COLUMNS',m,'CUTS',len(left),len(right),'COINCIDENT',len(left&right))
assert (m,len(left),len(right),len(left&right))==(56574336,6905,13814,2)
assert (a/'expiry.tsv').read_bytes()==(b/'expiry.tsv').read_bytes()
assert (a/'counts.tsv').read_bytes()==(b/'counts.tsv').read_bytes()
assert changes(a)==changes(b)
k=0
for s,t in zip(table(a,'steps'),table(b,'steps'),strict=True):
    assert s[:4]==t[:4] and 0<s[4]<t[4]
    k+=1
assert k==8180
print('SAME_CURVE',k,'SEAM_EDGES',s[-1],t[-1])
