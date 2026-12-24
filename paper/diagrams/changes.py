"""Two one-unit changes to the annulus. Run with python3 -B changes.py."""
from draw import Canvas,root,norm,blue,gray,pale,light,ink,white
from math import sqrt
import csv

if not __debug__:
    raise RuntimeError("Run with assertions enabled.")
R = 80_000_000
with (root/'data/survival.tsv').open() as f:
    counts = {int(t['width']): (int(t['successful_starts']), int(t['crossing_components']))
              for t in csv.DictReader(f,delimiter='\t')}
assert [counts[w] for w in [6162,6163,15636,15637]] == [(50592,520),(50592,519),(203,2),(51,1)]

def walk(file):
    return [tuple(map(int,s.split())) for s in (root/'data'/file).read_text().splitlines()]
P,M,Q = walk('meeting.xy')[3783:3786]
z = 45_917_485,65_529_274
survivor = next(p for p in walk('A.xy') if norm(p) >= (R+15631)**2)
assert all((R+6157)**2 <= norm(p) <= (R+6162)**2 for p in (P,Q))
assert (R+6162)**2 < norm(M) <= (R+6163)**2
assert (R+15630)**2 <= norm(z) < (R+15631)**2
assert (R+15631)**2 <= norm(survivor) <= (R+15636)**2

C = Canvas('Two ways to lose a crossing component',1000,334,
    'The finishing collar shifts one unit right in both panels. Two paths can now join through M. At the later width the path ending at z fails to reach the new collar.')
C.line(500,10,500,328,light,2)
for x,w,title in [(0,6162,'Two groups join'),(500,15636,'One group falls short')]:
    C.label(x+250,29,title,25,700,'middle')
    C.label(x+250,61,f'Width {w:,}  →  {w+1:,}',22,400,'middle')
    # In each panel shaded bands extend from the collar threshold to the outer radius.
    def u(p):return x+153+43*(sqrt(norm(p))-R-(w-6))
    for off,y,shade,t in [(153,78,pale,'Old collar'),(196,106,'#c6d7e2','New collar')]:
        C.box(x+off,y,258,25,shade)
        C.label(x+off+129,y+20,t,21,600,'middle')
    C.line(x+153,103,x+153,246,gray,1.8,stroke_dasharray='5 4')
    C.line(x+196,132,x+196,246,blue,2.2)
    for y,point,starts,name in ([(161,P,60,'P'),(221,Q,119,'Q')] if not x else
                               [(161,z,152,'z'),(221,survivor,51,'')]):
        C.label(x+127,y+7,f'{starts} starts',21,400,'end')
        C.line(x+136,y,u(point),y,ink,3.5)
        C.dot(u(point),y,4.0 if point==z else 6.5)
        if point == z:
            C.label(x+210,y+7,'z falls 0.154 short',21,600)
        elif name:
            C.label(u(point),y+(-11 if point==P else 27),name,21,700,'middle')
    if not x:
        C.path([(u(P),161),(u(M),191),(u(Q),221)],blue,4)
        C.dot(u(M),191,7.5,blue)
        C.label(u(M)+14,199,'M',22,700)
    C.line(x+25,258,x+475,258,light,1.5)
    for i,label in enumerate(['Successful starts','Crossing components']):
        C.label(x+25,287+i*35,label,21,400)
        C.label(x+472,287+i*35,f'{counts[w][i]:,}  →  {counts[w+1][i]:,}',22,700,'end')
C.save('two-changes')
