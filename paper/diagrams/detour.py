"""The walk is drawn to scale. See verify_gates.py for the closure checks."""
from draw import *
from math import ceil
from collections import defaultdict
X,Y=5419264,23373690
walk=[]
for line in (root/'data/gates.log').read_text().splitlines():
 if line.startswith('WALK'):
  i,x,y,s=map(int,line.split()[1:])
  assert i==len(walk) and norm((x,y))==s
  walk.append((x-X,y-Y))
A,U,V,G,B=[walk[x] for x in (0,3,4,7,12)]
assert len(walk)==13 and max(p[0] for p in walk)==G[0]==13
assert all(0<d2(p,q)<=34 for p,q in zip(walk,walk[1:]))
assert d2(A,U)==d2(V,G)==170 and G[0]-B[0]==20
for v in range(-3,4):
 m=norm((X+8,Y+v))
 assert not m%({1:5,3:3}.get(abs(v),2))
groups=defaultdict(set)
for row in csv.DictReader((root/'data/gates.csv').open()):
 key=(int(row["omitted_x"])-X,int(row["omitted_y"])-Y)
 if row["role"]=="inside":
  groups[key].add((int(row['x'])-X,int(row['y'])-Y))
assert len(groups[U])==7 and groups[V]==groups[U]|{U} and groups[V]<groups[G]
assert (B not in groups[G]) and len(groups[G])==57
assert V in groups[G] and G not in groups[V]
rds=list(csv.DictReader((root/'data/rounds.csv').open()))
assert sum(int(row['new_owned_primes']) for row in rds[2:])==667933670
assert sum(int(row['new_owned_primes']) for row in rds[2::2])==632553411
C=Canvas('A compulsory detour',1000,565,'Walk of twelve jumps between two primes to the left of the cut. The three ringed primes occur in order on every route. The last lies thirteen units right of the cut.')
def pos(p):
 a,b=p;return 319+19*a,315-19*b
C.box(34,38,285,476,pale)
C.line(319,36,319,516,gray,2.2,stroke_dasharray="7 6")
C.label(310,23,'Cut',21,700,'middle')
C.label(146,23,'Left',20,600,'middle',gray)
C.label(456,23,'Right',20,600,'middle',gray)
for v in [-15,-10,-5,0,5,10,15]:
 x,y=pos((v,-10))
 C.label(x,542,str(v).replace('-','−'),19,400,'middle')
 C.line(x,515,x,522,gray,1.5)
for v in [-10,-5,0,5,10]:
 x,y=pos((-15,v));C.label(x-5,y+7,str(v).replace('-','−'),18,400,'end')
 C.line(x,y,603,y,light,1.2)
for u in range(-15,16):
 for v in range(-10,15):
  C.dot(*pos((u,v)),1.1,light)
C.path([pos(p) for p in walk],blue,4.3)
for p in walk:C.dot(*pos(p),6.6,blue,white,1.5)
for p,x,y,id in ((A,-15,0,'A'),(U,13,-18,'U'),(V,9,-19,'V'),(G,-35,-7,'G'),(B,-21,27,'B')):
 u,v=pos(p)
 C.label(u+x,v+y,id,24,700,'end' if x<0 else 'start')
 if p in (U,V,G): C.dot(u,v,11,'none',ink,2.2)
C.line(633,23,633,541,light,2)
C.label(664,37,'One shortest walk',26,700)
C.label(665,75,'Step',20,600)
C.label(821,75,'x',20,600,'end')
C.label(920,75,'y',20,600,'end')
C.line(664,86,974,86,light,1.6)
for k,(u,v) in enumerate(walk):
 y=115+34*k
 bold={0:'A',3:'U',4:'V',7:'G',12:'B'}.get(k)
 if bold:C.box(658,y-23,320,32,pale)
 for x,st in zip((705,821,920),(k,u,v)):
  C.label(x,y,str(st).replace('-','−'),21,700 if bold else 400,'end')
 if bold:C.label(961,y,bold,21,700,'end',blue)
C.save('detour')
