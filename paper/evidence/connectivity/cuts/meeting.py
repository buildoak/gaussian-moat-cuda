"""Check the one-prime merger by direct searches on the closed component.
With only the archived text, check the explicit walk and its two shorter crossings.
Supply the reconstructed .sites file for the test of necessity.
"""
from pathlib import Path
from collections import Counter
import csv,hashlib,json,sys,struct
from math import isqrt
assert __debug__
base=Path(sys.argv[1])
R=80_000_000
prime=(49_000_506,63_245_051)
thin,thick,finish=(R+6162)**2,(R+6163)**2,(R+6157)**2
def norm(p):return p[0]**2+p[1]**2
def jump(p,q):return (p[0]-q[0])**2+(p[1]-q[1])**2
def pack(p):return (p[0]<<32)|p[1]
def unpack(z):return z>>32,z&0xffffffff
def valid(p):
    x,y=p
    n=norm(p)
    if not (0<x<y and R**2<=n<=thick and n%4==1):return False
    d=n-1
    while d%2==0:d//=2
    for a in (2,3,5,7,11,13,17,19,23,29,31,37):
        v=pow(a,d,n)
        if v in (1,n-1):continue
        e=d
        while e*2<n-1:
            v=v*v%n;e*=2
            if v==n-1:break
        else:return False
    return True

classes={}
with (base/'classes.tsv').open() as f:
    for t in csv.DictReader(f,delimiter='\t'):
        x,y,c=map(int,t.values())
        assert (x,y) not in classes and norm((x,y))<=(R+6)**2 and valid((x,y))
        classes[x,y]=c
assert Counter(classes.values())=={60:60,119:119}
path=[tuple(map(int,row.split())) for row in (base/'meeting.xy').read_text().splitlines()]
assert len(path)==len(set(path))==7024 and all(map(valid,path))
assert all(1<=jump(a,b)<=36 for a,b in zip(path,path[1:]))
assert classes[path[0]]==60 and classes[path[-1]]==119
assert [p for p in path if norm(p)>thin]==[prime]
i=path.index(prime)
a,b=path[i-1],path[i+1]
assert norm(a)>=finish and norm(b)>=finish
assert jump(a,b)>36 and jump(a,prime)==36 and jump(prime,b)==20
print('WALK',len(path)-1,'PIVOT',i,*prime,norm(prime))
print('TWO_CROSSINGS',i-1,len(path)-2-i,'DIRECT_JUMP_SQUARED',jump(a,b))
if len(sys.argv)==2:sys.exit(0)
body=Path(sys.argv[2]).read_bytes()
entry,=[r for r in json.loads((base/'groups.json').read_text()) if r['joined_from']==6163]
assert entry['inner_sites']==179 and hashlib.sha256(body).hexdigest()==entry['site_sha256']
nodes={p for p, in struct.iter_unpack('<Q',body) if norm(unpack(p))<=thick}
assert len(nodes)==521696 and all(pack(p) in nodes for p in path)
assert {unpack(p) for p in nodes if norm(unpack(p))<=(R+6)**2}==set(classes)
assert min(x for x,y in map(unpack,nodes))>6 and min(y-x for x,y in map(unpack,nodes))>12
jumps=[(x<<32)+y for x in range(-6,7) for y in range(-6,7)
       if 0<x*x+y*y<=36 and (x+y)%2==0]
def search(pool,start):
    marked=set([pack(start)])
    pending=[pack(start)]
    while pending:
        v=pending.pop()
        for k in jumps:
            z=v+k
            if z in pool and z not in marked:
                pending.append(z)
                marked.add(z)
    return marked
for name,pool in [('width_6162',{z for z in nodes if norm(unpack(z))<=thin}),
                  ('width_6163_without_pivot',nodes-{pack(prime)})]:
    groups=[]
    for s,leg in [(path[0],a),(path[-1],b)]:
        seen=search(pool,s)
        assert {p for p in classes if pack(p) in seen}=={p for p,m in classes.items() if m==classes[s]}
        assert pack(leg) in seen
        groups.append(seen)
    assert not (groups[0]&groups[1])
    print(name,len(pool),*(len(g) for g in groups))
seen=search(nodes,path[0])
assert all(pack(p) in seen for p in classes)
print('width_6163',len(nodes),len(seen))
print('MERGER_CHECK_PASS')
