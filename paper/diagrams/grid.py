"""The same change of radius enlarges the grid and removes two marks."""
from draw import *
from itertools import combinations
A,B=annulus(35,47),annulus(35,48)
u,v=tiles(A),tiles(B)
assert len(u)==28 and len(v)==30 and v-u=={(15,45),(25,40)}
assert {p for p in B if 25<=p[0]<=30 and 40<=p[1]<=45}=={(25,40),(26,40)}
def halo(L):return sorted(p for p in L if 13<=p[0]<=22 and 33<=p[1]<=42 and gaussian(p))
H=halo(A)
assert H==halo(B) and len(H)==17
marks={p for p in H if norm(p)>=45**2}
assert marks=={(17,42),(20,41)} and all(37**2<norm(p)<46**2 for p in H)
walk=[(16,35),(18,35),(18,37),(17,38)]
assert set(walk)<=set(H)
C=Canvas('Which squares do we keep?',1000,461,'Left, job selection before sieving. Right, the seventeen primes in the survey of the retained square T. The heavy path joins two ports. Both rings lie between radii 45 and 46.')
text=C.label
text(9,25,'1   Choose the squares',24,700)
text(490,25,'2   Survey T and mark its groups',24,700)
C.line(457,7,457,452,light,1.6)
# The vertical range of selected squares is 20 to 50.
def left(a,b):return 48+a*10,367-(b-20)*10
for (a,b) in sorted(v):
 x,y=left(a,b+5)
 C.box(x,y,50,50,white if (a,b) not in u else pale,gray,1.6)
 if (a,b) not in u:
  C.box(x+1,y+1,48,48,'none',ink,2.6)
  text(x+25,y+34,'+',32,700,'middle')
 if (a,b)==(15,35):
  C.box(x+1,y+1,48,48,blue,ink,2.6)
  text(x+25,y+34,'T',26,700,'middle',white)
for k in range(0,36,5):
 x,y=left(k,20)
 text(x,390,k,19,400,'middle')
for k in range(20,51,5):
 x,y=left(0,k)
 text(x-8,y+6,k,19,400,'end')
text(424,390,'a',20,700)
text(31,50,'b',20,700,'end')
text(8,426,'28 jobs at 47. Add the two marked + at 48.',20,500)
def right(p):
 x,y=p;return (550+33*(x-13),365-33*(y-33))
x,y=right((15,40));C.box(x,y,165,165,pale,gray,2)
for k in range(13,23):
 x,y=right((k,33))
 text(x,390,k,19,400,'middle')
 for j in range(33,43):C.dot(*right((k,j)),1.7,light)
for k in range(33,43):
 x,y=right((13,k))
 text(527,y+6,k,19,400,'end')
text(877,390,'a',20,700)
text(525,50,'b',20,700,'end')
# The box is the exact extent of the halo. Arcs show the test for the two marks.
C.box(550,68,297,297,'none',gray,1.8,stroke_dasharray='7 6')
for rr in (45,46):
 a0=sqrt(rr*rr-42**2)
 arc=[right((a,sqrt(rr*rr-a*a))) for k in range(101) for a in [a0+(22-a0)*k/100]]
 C.path(arc,blue,2.3)
 x,y=arc[-1]
 C.line(x,y,x+20,y,blue,1.4)
 text(x+27,y+7,'r = '+str(rr),21,600,'start',blue)
for p,q in combinations(H,2):
 if d2(p,q)<=4:C.line(*right(p),*right(q),gray,1.9)
C.path(list(map(right,walk)),blue,6)
for p in H:
 C.dot(*right(p),7,blue if p in walk else ink,white,1.5)
 if p in marks:C.dot(*right(p),10,'none',ink,2.1)
text(492,426,'The outer collar begins at 45, then at 46.',20,500)
text(492,452,'Both rings lose their marks. The path remains.',20,500)
text(8,452,'The sides of each square have length five.',20,500)
C.save('job-choice')
