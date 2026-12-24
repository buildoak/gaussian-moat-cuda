"""Check the two intersections and the threshold arithmetic. Draw the real final steps and a schematic of the proof. The full graph proof is separate."""
from draw import *
from itertools import pairwise
from collections import Counter
def tsv(n):
 with (root/'data'/(n+'.tsv')).open() as f:return list(csv.DictReader(f,delimiter='\t'))
def read(n):return [tuple(map(int,q.split())) for q in (root/'data'/(n+'.xy')).read_text().splitlines()]
A,B=map(read,'AB')
r=80000000;w=15787
F=(6707370,79734161);Y=(6707371,79734156)
assert [len(A),len(B)]==[9354,13406] and A[0]!=B[0]
for p in (A,B):
 assert all(r*r<=norm(x)<=(r+w)**2 for x in p)
 assert norm(p[0])<=(r+6)**2 and norm(p[-1])>=(r+w-6)**2
 assert all(0<d2(x,y)<=36 for x,y in pairwise(p)) and p[-2:]==[Y,F]
def edge(a,b):return tuple(sorted([a,b]))
def edges(p):return {edge(a,b) for a,b in pairwise(p)}
common=edges(A)&edges(B)
sites=set(A)&set(B)
assert (len(common),len(sites))==(811,1612)
assert {edge((int(d['a']),int(d['b'])),(int(d['c']),int(d['d']))) for d in tsv('required-edges')}==common
assert {(int(d['x']),int(d['y'])) for d in tsv('required-interior')}|{F}==sites
assert isqrt(norm(F))-r+6==15787 and isqrt(norm(Y))-r+6==15782
deletions=tsv('deletions')
checks={(d['kind'],d['rank']):int(d['max_squared_without']) for d in tsv('flood')}
assert len(deletions)==len(checks)==2423
thresholds={'jump':Counter(),'prime':Counter()}
for d in deletions:
 k=d['kind'];p=int(d['x']),int(d['y'])
 if k=='jump':assert edge(p,(int(d['other_x']),int(d['other_y']))) in common
 else:assert p in sites
 m=checks[k,d['rank']]
 assert m==int(d['max_squared_without']) and isqrt(m)-r+6==int(d['last_width_without'])
 thresholds[k][isqrt(m)-r+7]+=1
for row in tsv('survival'):
 w=int(row['width'])
 for kind,t in thresholds.items():
  key='compulsory_'+kind+'s'
  expected='NA' if w>=15788 else str(0 if w<=15636 else sum(n for k,n in t.items() if k<=w))
  assert expected==row[key],(w,kind)
C=Canvas('What two walks can certify',1000,579,'The final portions of two observed walks share their first and last jumps here. These are common jumps 810 and 811 along the entire crossing. At right all 812 pieces are indicated schematically after deletion of the common edges.')
C.label(31,30,'The ends of two walks',24,700)
u,v=6707348,79734117
def pos(q):return 63+(q[0]-u)*10.7,522-(q[1]-v)*10.7
for x in range(0,27,5):
 a,b=pos((u+x,v))
 C.label(a,550,x,19,400,'middle')
 for y in range(0,45,5):
  C.dot(*pos((u+x,v+y)),1.7,light)
for y in range(0,45,5):
 a,b=pos((u,v+y)); C.label(a-17,b+6,y,19,400,'end',gray)
C.label(364,550,'x',20,600);C.label(21,61,'y',20,600)
for w,dr in ((A,False),(B,True)):
 q=w[w.index((u,v)):]
 assert sum(edge(a,b) in common for a,b in pairwise(q))==2
 for a,b in pairwise(q):
  k=edge(a,b) in common
  C.line(*pos(a),*pos(b),ink if k else blue,6.5 if k else 3.5,stroke_dasharray="7 4" if dr and not k else None)
 for a in q:
  C.dot(*pos(a),5.8 if a in sites else 4.7,ink if a in sites else blue,white,1)
for q,l,dy in ((Y,'Y',3),(F,'F',6)):
 a,b=pos(q);C.label(a-18,b+dy,l,22,700,'end')
C.line(416,16,416,556,light,1.5)
C.label(450,30,'The whole component',24,700)
C.label(451,72,'Delete every jump the two walks share.',22)
C.label(451,103,'Where can the other jumps take us?',22)
for x,l in [(499,'1'),(623,'2'),(799,'811'),(923,'812')]:
 C.box(x-42,165,84,66,pale,ink,1.7,rx=12)
 C.label(x,206,l,22,700,'middle')
C.label(499,145,'51 starts',20,600,'middle');C.label(923,145,'Finish F',20,600,'middle')
for x,y in [(541,581),(665,686),(736,757),(841,881)]:
 C.line(x,198,y,198,ink,5,stroke_dasharray='6 5')
C.label(711,204,'···',36,700,'middle')
C.label(451,278,'812 pieces remain. Restore one jump',22)
C.label(451,309,'between each pair of neighbours.',22)
C.label(451,340,'Every crossing must use all 811.',22,700)
C.line(450,369,963,369,light,1.6)
for y,s,d,k in [(412,'First walk, 9,353 jumps',False,False),(458,'Second walk, 13,405 jumps',True,False),(504,'Shared jumps',False,True)]:
 C.line(456,y,523,y,ink if k else blue,6 if k else 3.5,stroke_dasharray='7 4' if d else None)
 C.label(544,y+7,s,22)
C.label(450,554,'Right-hand drawing schematic.',19,400,'start',gray)
C.save('two-walks')
