"""From a geometric test to a graph. Both drawings use the same coordinates."""
from draw import *
from itertools import combinations
H={(a,b) for a in range(13,23) for b in range(28,38)}
L=H & annulus(35,47)
V={p for p in L if gaussian(p)}
I={p for p in V if norm(p)<=37**2}
E=[(p,q) for p,q in combinations(sorted(V),2) if d2(p,q)<=4]
assert (len(H),len(L),len(V),len(E))==(100,73,10,9),len(E)
assert I=={(15,32),(20,31)} and max(norm(p) for p in V)<45**2
C=Canvas('From a square of the grid to its local graph',1000,450,'At lower-left corner (15, 30), side 5, margin 2, we have 73 of 100 halo sites in the tested region. Ten are prime, in groups of four and six. Each meets the inner collar.')
text=C.label
C.line(492,14,492,438,light,1.5)
for panel,lab in enumerate(['Which lattice points belong to R?','Which jumps belong to the tile?']):
 text(9+panel*510,26,lab,24,700)
 def pt(x,y):
  return 84+panel*510+(x-13)*33,358-(y-28)*33
 x,y=pt(15,35);C.box(x,y,165,165,pale,gray,1.9)
 x,y=pt(13,37);C.box(x,y,297,297,'none',gray,1.7,stroke_dasharray='6,4')
 for m in range(13,23):
  x,y=pt(m,28);text(x,385,m,19,400,'middle')
 for m in range(28,38):
  x,y=pt(13,m);text(x-17,y+6,m,19,400,'end')
 text(x-16,47,'y',18,700,'end')
 text(pt(22,28)[0]+30,385,'x',18,700)
 if panel==0:
  C.path([pt(k/10,sqrt(35**2-(k/10)**2)) for k in range(130,211)],blue,2.2)
  for p in sorted(H):
   if p in L:C.dot(*pt(*p),4.9,ink)
   else:C.dot(*pt(*p),4.6,white,gray,1.4)
  text(15,419,'73 sites in the annulus. Hollow dots lie',21)
  text(15,444,'inside the circle of radius 35.',21)
 else:
  for p,q in E:C.line(*pt(*p),*pt(*q),blue,3.4)
  for p in sorted(V):
   C.dot(*pt(*p),7.5,ink,white,1)
   if p in I:C.dot(*pt(*p),12.8,'none',ink,2.5)
  text(526,419,'10 primes. Each of the two groups has',21)
  text(526,444,'one prime in the inner collar (ringed).',21)
C.save('halo-graph')
