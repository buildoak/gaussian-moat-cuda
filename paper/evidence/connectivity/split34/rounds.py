"""An independent, synchronous propagation check for the two K34 binary summaries."""
from array import array
from collections import Counter
from hashlib import sha256
from pathlib import Path
import csv, json, struct, sys

if sys.byteorder!='little' or array('I').itemsize!=4 or not __debug__:
    raise SystemExit('Use a little-endian host with four-byte uints and assertions enabled.')
left,right,ref,expected,out=map(Path,sys.argv[1:])
out.mkdir()
record=json.loads(ref.read_bytes())
proof=json.loads(expected.read_bytes())
cut=21169
lo,hi=21168,92489
contacts=1329392
sides=['left','right']
def extract(q,arc):
    b=arc.read_bytes()
    assert len(b)==record["bytes"][q]
    assert sha256(b).hexdigest()==record['digests'][q]
    assert b[:8]==b'GM34CUT1'
    header=struct.unpack_from('<8I10Q',b,8)
    assert header[:6]==(q+1,24289458,cut,67090,lo,hi)
    n=header[6]
    assert n==record['local_roots'][q] and header[7:9]==(contacts,3535361206)
    assert header[12:]==(0,)*6  # no already-retired source groups
    rows=memoryview(b)[120+28*n:].cast('I')
    labels=array('I')
    counts=[]
    start=0
    for _ in range(lo,hi+1):
        k=rows[start]
        assert 0<=k<=192
        counts.append(k)
        labels.frombytes(rows[start+1:start+1+k].tobytes())
        start+=1+k
    assert start==len(rows) and len(labels)==contacts and max(labels)<n
    return b,n,labels,counts
a=extract(0,left)
b=extract(1,right)
D=[a,b]
assert a[3]==b[3]
def group(q,i):
    assert 0<=i<D[q][1]
    return struct.unpack_from('<QQIII',D[q][0],120+28*i)

# Mark just the left group that touches the source, with no communication.
unknown=255
level=[bytearray([unknown])*s[1] for s in D]
parent=[array('i',[-1])*s[1] for s in D]
seeds=[]
for q in [0,1]:
    for i in range(D[q][1]):
        if group(q,i)[4]&1:
            assert q==0
            level[q][i]=0
            seeds.append(i)
assert len(seeds)==1
# Each round can use only marks made in the preceding round.
for d in range(1,100):
    q=d%2
    old,new=level[1-q],level[q]
    added=0
    for edge,(i,j) in enumerate(zip(D[1-q][2],D[q][2],strict=True)):
        if old[i]==d-1 and new[j]==unknown:
            new[j]=d
            parent[q][j]=edge
            added+=1
    if not added:
        break
else:
    raise ValueError('No closure')
# A path from the seed needs at least d contacts to reach a label at depth d,
# because an edge can increase the depth by at most one.
for i,j in zip(a[2],b[2],strict=True):
    u,v=level[0][i],level[1][j]
    assert (u==v==unknown) or (max(u,v)<unknown and abs(u-v)==1)
weights=Counter()
counts=Counter()
top=[]
far=(0,0,0)
for q in [0,1]:
    for i,z in enumerate(level[q]):
        if z==unknown: continue
        assert z%2==q
        mass,s,x,y,f=group(q,i)
        assert not f&2 and x*x+y*y==s
        if z:
            e=parent[q][i]
            assert e>=0 and D[q][2][e]==i and level[1-q][D[1-q][2][e]]==z-1
        counts[z]+=1
        weights[z]+=mass
        far=max(far,(s,x,y))
        if z==d-1: top.append(i)
assert counts=={int(k):v for k,v in proof['groups_by_distance'].items()}
assert weights=={int(k):v for k,v in proof['primes_by_distance'].items()}
assert list(far)==proof['maximum']
assert sum(weights.values())+634==proof['total_reached']==6712781530440
assert sum(weights[z] for z in range(2,d,2))==proof['left_via_right']==632553411
assert d==15 and len(top)==1 and weights[d-1]==7
with (out/'rounds.csv').open('x') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow(['contacts','side','new_groups','new_owned_primes','reached_including_prefix'])
    total=634
    for z in range(d):
        total+=weights[z]
        w.writerow([z,sides[z%2],counts[z],weights[z],total])
# The parent of each marked group is a concrete coordinate in the contact array.
i=top[0]
wanted={}
chain=[]
for z in range(d-1,-1,-1):
    q=z%2
    mass,s,x,y,_=group(q,i)
    e=parent[q][i]
    chain.append(dict(level=z,side=sides[q],index=i,owned=mass,maximum=[x,y],incoming=e))
    if z:
        wanted[e]=chain[-1]
        i=D[1-q][2][e]
assert i==seeds[0] and e==-1
del chain[-1]['incoming']
ends=[]
e=0
for row,k in enumerate(a[3],lo):
    for j in range(k):
        if e in wanted:
            wanted[e].update(row=row,ordinal=j)
        if a[2][e]==top[0]:
            ends.append([row,j,b[2][e]])
        e+=1
assert ends and all('ordinal' in r for r in chain[:-1])
(out/'chain.json').write_text(json.dumps(dict(path=chain[::-1],last_contacts=ends),indent=2)+'\n')
print('CLOSURE_PASS',d-1,len(top),weights[d-1],chain[0],ends)
