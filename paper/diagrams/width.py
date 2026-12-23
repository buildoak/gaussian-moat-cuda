"""Survival by integer width. Plot each positive step, with no log of zero."""
from draw import *
from itertools import pairwise
from math import log10
from collections import Counter
def read(n):
 with (root/'data'/n).open(encoding='utf-8') as f:
  return list(csv.DictReader(f,delimiter='\t'))
a=read('survival.tsv');assert len(a)==15778
T={int(r['width']):r for r in a};assert list(T)==list(range(13,15791))
for key in ('successful_starts','crossing_components'):
 assert all(int(x[key])>=int(y[key]) for x,y in pairwise(a))
 assert [w for w,row in T.items() if int(row[key])==0]==[15788,15789,15790]
assert all(int(r['successful_starts'])>=int(r['crossing_components'])>=int(r['components_in_wide_graph']) for r in a)
assert [(int(T[w]['successful_starts']),int(T[w]['crossing_components'])) for w in [6162,6163,15636,15637,15787]]==[(50592,520),(50592,519),(203,2),(51,1),(51,1)]
C=Canvas('How many starts still work?',1000,553,'For integer widths 13 to 15787 the blue upper step gives successful starting primes and the lower black step gives crossing components. The vertical scale is logarithmic. Both numbers are zero at the next width.')
Y=lambda y:440-51*log10(y)
X=lambda x:126+(x-13)*828/(15788-13)
for k in range(8):
 v=10**k;y=Y(v)
 C.line(125,y,955,y,light,1.4)
 C.label(113,y+6,f'{v:,}',19,400,'end')
for k in range(2000,14001,2000):
 u=X(k)
 C.line(u,65,u,447,pale,1.5)
 C.label(u,472,f'{k:,}',19,400,'middle')
for x in (13,15787):C.label(X(x),472,f'{x:,}',19,400,'middle')
C.label(548,504,'Width of the annulus in lattice units',21,600,'middle')
C.label(547,544,'At width 15,788 both counts fall to zero.',22,700,'middle')
C.line(113,31,164,31,blue,5);C.label(176,39,'Successful starting primes',22,600)
C.line(534,31,585,31,ink,4);C.label(599,39,'Crossing components',22,600)
for key,color in [('successful_starts',blue),('crossing_components',ink)]:
 right=15788
 steps=[];last=None
 for w,r in T.items():
  if w>=right:break
  count=int(r[key])
  if last==count:continue
  if last:steps.append((X(w),Y(last)))
  steps.append((X(w),Y(count)));last=count
 steps.append((X(right),Y(last)))
 C.path(steps,color,3.6)
for w,label,yoff in [(6163,'50,592',-21),(6163,'519',36),(12288,'1,198',-20),(12288,'10',36)]:
 key='successful_starts' if yoff<0 else 'crossing_components'
 x=X(w);y=Y(int(T[w][key]));assert f"{int(T[w][key]):,}"==label
 C.dot(x,y,5.5,white,blue if yoff<0 else ink,2.4)
 x-=14
 C.box(x-44,y+yoff-19,88,23)
 C.label(x,y+yoff,label,20,700,'middle',blue if yoff<0 else ink)
C.save('survival')

R=80000000
p=[tuple(map(int,l.split())) for l in (root/'data/meeting.xy').read_text().splitlines()]
assert len(p)==7024 and all(0<d2(x,y)<=36 for x,y in pairwise(p))
assert [i for i,q in enumerate(p) if norm(q)>(R+6162)**2]==[3784]
A,M,B=p[3783:3786];assert M==(49000506,63245051)
assert all((R+6157)**2<=norm(q)<=(R+6163)**2 for q in (A,M,B))
assert d2(A,M)==36 and d2(M,B)==20 and d2(A,B)==80
C=Canvas('The last merger',1000,457,'Three primes on a path linking a group of sixty starts to one of 119. The central prime lies in the newly admitted strip. The old finish on either side remains a finish after the merger.')
def pos(x,y):return 331+29*x,185-29*y
def radial(x,r):return sqrt((R+r)**2-(M[0]+x)**2)-M[1]
def arc(r):
 return [pos(u/20,radial(u/20,r)) for u in range(-185,91)]
C.svg.append('<defs><clipPath id="view"><rect x="57" y="36" width="400" height="350"/></clipPath></defs><g clip-path="url(#view)">')
C.path(arc(6162)+arc(6163)[::-1],pale,0,pale)
for d in [6162,6163]:C.path(arc(d),gray,1.6,stroke_dasharray='6 4' if d==6162 else None)
for a in range(-9,5):
 for b in range(-7,6):C.dot(*pos(a,b),1.6,light)
C.line(*pos(-6,0),*pos(2,-4),gray,2.2,stroke_dasharray='6 5')
C.path([pos(-6,0),pos(0,0),pos(2,-4)],blue,4.5)
for v,st,dx,dy in [((-6,0),'P',-26,-7),((0,0),'M',14,-9),((2,-4),'Q',15,18)]:
 x,y=pos(*v);C.dot(x,y,7.5,ink,white,1.5);C.label(x+dx,y+dy,st,24,700)
 if st=='M':C.dot(x,y,13,'none',ink,2)
C.svg.append('</g>')
C.label(224,167,'36',21,700,'middle',blue)
C.label(335,251,'20',21,700,'middle',blue)
C.label(224,262,'80',21,700,'middle',gray)
for v in range(-8,5,2):
 C.label(pos(v,0)[0],413,str(v).replace('-','−'),19,400,'middle')
for v in range(-6,5,2):C.label(49,pos(0,v)[1]+7,str(v).replace('-','−'),19,400,'end')
C.label(440,445,'x',21,600);C.label(41,23,'y',21,600)
C.line(490,26,490,426,light,1.6)
C.label(523,48,'Two old finishes, one new prime',25,700)
C.label(523,91,'P and Q fall in both finishing collars.',21)
C.label(523,121,'The direct jump would be too long.',21)
C.label(523,151,'The two jumps through M both fit.',21)
for y,v in ((197,6162),(234,6163)):
 C.line(525,y,603,y,gray,2,stroke_dasharray='6 4' if v==6162 else None)
 C.label(621,y+7,'Outer circle at width '+f'{v:,}',21)
C.line(524,273,957,273,light,1.6)
for x,strings in ((525,('Width','Successful starts','Crossing components')),(853,('6,162','50,592','520')),(962,('6,163','50,592','519'))):
 for i,s in enumerate(strings):C.label(x,315+42*i,s,21,700 if i in [0,2] else 400,'start' if x==525 else 'end')
C.save('merger')
