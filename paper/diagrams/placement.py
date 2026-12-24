"""Draw the walk in the interval proof and the measured placements of two components."""
from math import isqrt
from draw import Canvas, root, blue, ink, pale, light, gray, white
import re

# The vertical direction is distance from the origin. The horizontal
# direction is the order of the vertices on the walk, not a coordinate.
C=Canvas('Where to begin and where to stop',1000,370,
  'Radius along a schematic walk. After its final visit below the inner circle '
  'the walk enters at T. The first landing in the outer collar is B. Only the dark part is needed.')
low,high,d=266,73,46
y=[339,302,259,238,277,254,212,173,197,161,126,102,134,98,57,39]
assert max(abs(a-b) for a,b in zip(y,y[1:])) <= d
j=next(i for i,q in enumerate(y) if q<=high+d)
i=1+max(k for k in range(j) if y[k]>low)
assert (i,j)==(5,11) and all(high<=u<=low for u in y[i:j+1])
def x(k): return 194+k*50
for v,name in [(high,'Outer collar'),(low-d,'Inner collar')]:
    C.box(165,v,815,d,pale)
    C.label(145,v+d/2+7,name,21,600,'end')
    C.line(165,v,980,v,gray,1.4)
    C.line(165,v+d,980,v+d,gray,1.4)
C.label(146,33,'Radius',21,600,'end')
C.label(858,349,'Order of visits',20,400,'middle',gray)
C.path([(739,342),(770,342)],gray,2)
C.path([(943,342),(976,342),(966,336)],gray,2)
C.line(976,342,966,348,gray,2)
for k in range(len(y)-1):
    if i<=k<j:C.line(x(k),y[k],x(k+1),y[k+1],blue,5)
    else:C.line(x(k),y[k],x(k+1),y[k+1],gray,3,stroke_dasharray='7 5')
for k,v in enumerate(y):
    if i<=k<=j:C.dot(x(k),v,9 if k in (i,j) else 6.5,blue)
    else:C.dot(x(k),v,6,white,gray,2.4)
C.label(x(0)-18,347,'m',22,600,'end')
C.label(x(15)+15,45,'M',22,600)
C.label(x(i)-29,y[i]-9,'T',23,700,'start',blue)
C.label(x(j)-26,y[j],'B',23,700,'middle',blue)
C.label(395,325,'Last visit below the inner circle',21,400,'middle')
C.line(x(4),290,x(4),303,gray,1.8)
C.label(x(j),40,'First arrival in the outer collar',21,400,'middle')
C.line(x(j),51,x(j),65,gray,1.8)
C.save('last-entry')

# Radii are exact integers, calculated from the recorded squared extrema.
log=(root.parent/'evidence/components/rectangles.log').read_text()
bands=[]
for lo,hi in re.findall(r'nearest=.*?norm=(\d+) farthest=.*?norm=(\d+)',log):
    first=isqrt(int(lo)-1)+1-6
    last=isqrt(int(hi))+6-15636
    bands.append((first,last))
assert bands==[(79999112,80000151),(79998224,80000000)]
a,b=max(m for m,M in bands),min(M for m,M in bands)
assert b-a+1==889
C=Canvas('Where each component supplies a crossing',1000,304,
   'Intervals of integer inner radii at width 15,636. The component through z starts earlier. '
   'Both supply crossings at 889 positions. At 80,000,001 F still supplies a crossing and z does not.')
def pos(n):return 156+(n-79998224)*786/1927
C.box(pos(a),47,pos(b)-pos(a),178,pale)
for v in (a,b):
    for start,end in ([(47,188),(222,225)] if v==a else [(47,51),(83,225)]):
        C.line(pos(v),start,pos(v),end,gray,1.6,stroke_dasharray='5 4')
C.label((pos(a)+pos(b))/2,30,'Both at 889 integer radii',22,700,'middle')
for k,(start,end) in enumerate(bands):
    y=92+91*k
    C.label(128,y+8,('Through F','Through z')[k],22,700,'end')
    col=(blue,ink)[k]
    C.line(pos(start),y,pos(end),y,col,7)
    for n,align in [(start,'start'),(end,'end')]:
        C.dot(pos(n),y,8,col)
        C.label(pos(n)+(9 if align=='start' else -9),y-18,f'{n:,}',21,600,align,col)
    C.label((pos(start)+pos(end))/2,y+30,f'{end-start+1:,} placements',20,400,'middle')
C.line(136,237,972,237,gray,1.6)
for r in (79998500,79999000,79999500,80000000):
    C.line(pos(r),237,pos(r),246,gray,1.6)
    C.label(pos(r),267,f'{r:,}',20,400,'middle')
C.label(555,298,'Inner radius at fixed width 15,636',21,600,'middle')
C.save('placements')
