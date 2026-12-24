"""Detect the missing jump explicitly, even with free identification of all copies."""
from draw import *
from itertools import combinations
from collections import deque
A=annulus(6,23);Q=sorted(filter(gaussian,A));T=tiles(A)
def inside(t,p):
 return all(t0-2<=x<=t0+7 for t0,x in zip(t,p))
H={t:{p for p in Q if inside(t,p)} for t in T}
E={e for e in combinations(Q,2) if d2(*e)<=4}
def covered(t):return {(p,q) for p,q in E if p in H[t] and q in H[t]}
drop=(5,10)
U=T-{drop}
L=set.union(*(covered(t) for t in U))
v,w=(7,12),(8,13)
I={p for p in Q if norm(p)<=8**2};O={p for p in Q if norm(p)>=21**2}
assert (len(T),len(Q),len(E),len(I),len(O),len(H[drop]))==(16,46,57,5,6,21)
assert not (I|O)&H[drop] and set(Q)==set.union(*(H[t] for t in U))
assert L|covered(drop)==E and E-L=={(v,w)}
def reach(G):
 todo=deque((p,[p]) for p in sorted(I));seen=I.copy()
 while todo:
  p,walk=todo.popleft()
  if p in O:return walk
  for q in Q:
   if q not in seen and tuple(sorted((p,q))) in G:
    seen.add(q);todo.append((q,walk+[q]))
 return []
walk=reach(E);assert not reach(L) and len(walk)==10 and walk[4:6]==[v,w]
C=Canvas('Every prime survives',1000,592,'One local survey supplies the only edge between the two labelled primes. The heavy path from an inner to an outer mark uses it. The tinted rectangle is the omitted halo.')
def pos(p):
 x,y=p;return 63+26*x,534-26*(y-4)
C.box(*pos((3,17)),26*9,26*9,pale,gray,2,stroke_dasharray="7 4")
for x in range(0,17,2):
 a,b=pos((x,4));C.label(a,b+28,x,19,400,'middle')
for y in range(4,24,2):
 a,b=pos((0,y));C.label(a-18,b+6,y,19,400,'end')
for p in sorted(A): C.dot(*pos(p),1.2,light)
C.label(12,28,'b',20,700);C.label(502,562,'a',20,700)
for p,q in sorted(L):C.line(*pos(p),*pos(q),gray,2)
for part in (walk[:5],walk[5:]):C.path([pos(p) for p in part],blue,5)
C.line(*pos(v),*pos(w),ink,7,stroke_dasharray="8 4")
for p in Q:
 x,y=pos(p)
 if p in O:C.box(x-8,y-8,16,16,white,ink,2.3)
 if p in I:C.dot(x,y,10,white,ink,2.3)
 C.dot(x,y,6 if p in walk else 4.9,blue if p in walk else ink,white,1.0)
for p,x,y in [(v,229,301),(w,292,332)]:
 u,b=pos(p)
 C.line(u+(6 if x>u else -6),b+(5 if y>b else -5),x,y,ink,1.8)
 C.label(x-3 if x<u else x+3,y+7,'(%d, %d)'%p,21,700,'end' if x<u else 'start')
C.line(550,32,550,563,light,1.5)
C.label(586,64,'One survey fewer',26,700)
C.label(586,103,'K = 4   ·   Radii 6 and 23   ·   S = 5',21)
C.dot(601,155,10,white,ink,2.3);C.dot(601,155,5,ink)
C.box(593,189,16,16,white,ink,2.3);C.dot(601,197,5,ink)
C.box(586,228,30,20,pale,gray,2,stroke_dasharray="5 4")
C.line(584,280,618,280,blue,5)
C.line(584,322,618,322,ink,6,stroke_dasharray="8 4")
for y,s in zip((155,197,238,280,322),('In the inner collar','In the outer collar','Omitted halo','A crossing in nine jumps','The jump lost on omission')):
 C.label(638,y+7,s,21)
C.line(586,365,961,365,light,1.6)
for x,s,s1,s2,s3 in ((586,'Surveys','Primes','Jumps','Crossing'),(832,'16','46','57','Yes'),(949,'15','46','56','No')):
 for q,z in enumerate((s,s1,s2,s3)):
  C.label(x,408+q*44,z,23,700 if q in (0,3) else 400,'start' if x==586 else 'end')
C.save('coverage')
