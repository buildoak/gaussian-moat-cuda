"""Check an actual inward excursion. Draw the route and a schematic of the components."""
from itertools import pairwise
from draw import Canvas, root, norm, d2, blue, ink, gray, pale, light, white, sqrt

if not __debug__:
    raise RuntimeError("Run with assertions enabled.")

def gaussian(p):
    # Every site visited here is off-axis. The first twelve prime bases
    # decide primality throughout this range (Appendix D.10).
    x,y=p
    n=norm(p)
    assert 0<x<y and 10**12<n<2**54
    if n%2==0:
        return False
    s,d=0,n-1
    while not d%2:
        s+=1
        d//=2
    for a in (2,3,5,7,11,13,17,19,23,29,31,37):
        v=pow(a,d,n)
        if v in (1,n-1):
            continue
        for _ in range(s-1):
            v=v*v%n
            if v==n-1:
                break
        else:
            return False
    return True

R=80_000_000
W=15_636
a,b=6_703_500,79_718_625
offsets=[(23,23),(28,20),(24,16),(24,10),(20,6),(20,4),(14,4),(9,1),
         (4,0),(4,6),(0,8),(3,13),(7,17),(10,22),(13,25),(9,29)]
route=[(a+x,b+y) for x,y in offsets]
U,V=route[:2]
T,A=route[-2:]
candidates=[(U[0]+x,U[1]+y) for x in range(-6,7) for y in range(-6,7) if 0<x*x+y*y<=36]
assert len(candidates)==112 and [p for p in candidates if gaussian(p)]==[V]
assert all(R**2<=norm(p)<=(R+6)**2 for p in (U,T,A))
assert all(norm(p)<R**2 for p in route[1:-2])
assert all((d2(p,q)<=36)==(j==i+1) for i,p in enumerate(route) for j,q in enumerate(route) if j>i)
path=[tuple(map(int,s.split())) for s in (root/'data/A.xy').read_text().splitlines()]
assert len(path)==9354 and path[0]==A and path[-1]==(6707370,79734161)
finish=next(i for i,p in enumerate(path) if norm(p)>=(R+W-6)**2)
assert finish==9282 and path[finish]==(6707255,79734022)
walk=route[:-1]+path[:finish+1]
assert all(gaussian(p) for p in walk)
assert all(0<d2(p,q)<=36 for p,q in pairwise(walk))
assert all(R**2<=norm(p)<=(R+W)**2 for p in walk[14:])
assert len(walk)-1==9297
print('U has only one neighbour in 112 positions:',V,'squared jump',d2(U,V))
print('Return at jump 14:',T,'A at jump 15:',A,'first finish at 9297:',walk[-1])

C=Canvas('A start from which we must go inwards',1000,490,
    'Left, a path drawn to scale. From U the only jump is to V inside the inner circle. '
    'After another thirteen jumps the path returns at T and one later reaches A. '
    'Right, a schematic of two separate components, each with additional starts connected by inward detours.')
C.line(484,10,484,475,light,1.6)
C.label(236,30,'Fifteen jumps from U to A',24,700,'middle')
C.label(748,30,'Two separate components',24,700,'middle')
s=12
def xy(p):return 55+s*(p[0]-a),445-s*(p[1]-b)
def circle(r):
    return [(x,445-s*(sqrt(r*r-(a+(x-55)/s)**2)-b)) for x in range(19,469)]
edge=circle(R)
C.path(edge+circle(R+6)[::-1],pale,0,pale)
C.path(edge,gray,2.3)
C.path(circle(R+6),gray,1.4,stroke_dasharray='6 5')
C.label(29,128,'Inner collar',21,600)
C.label(227,289,'Inside the',21,400,'middle',gray)
C.label(227,316,'inner circle',21,400,'middle',gray)
C.dot(*xy(U),6*s,'none',blue,1.9,stroke_dasharray='6 5')
C.path([xy(p) for p in route],blue,4.2)
for p in route:C.dot(*xy(p),6.3,white,blue,3)
for p,x,y,t in [(U,337,148,'U'),(V,417,231,'V'),(A,157,72,'A'),(T,235,131,'T')]:
    C.dot(*xy(p),7.2,ink)
    C.label(x,y,t,23,700,'middle')
# Each link on the right denotes connectivity, potentially many jumps.
C.box(650,85,62,328,pale)
C.box(901,85,62,328,pale)
C.line(650,85,650,413,gray,2)
C.line(963,85,963,413,gray,2)
C.label(681,70,'Inner',20,600,'middle')
C.label(932,70,'Outer',20,600,'middle')
for y,num,other in [(143,51,174),(313,152,395)]:
    C.label(576,y-34,('Through A' if num==51 else 'Through z'),20,600,'middle')
    C.label(807,y-22,f'{num} starts',22,700,'middle')
    pts=[(681,y),(748,y+9),(798,y-2),(859,y+8),(932,y)]
    C.path(pts,ink,3.8)
    for x,v in pts:C.dot(x,v,6.7)
    bend=[(681,y+68),(611,y+72),(557,y+43),(581,y+5),(627,y-8),(681,y)]
    C.path(bend,blue,3.8)
    for x,v in bend[:-1]:C.dot(x,v,6.4,white,blue,3.3)
    C.label(728,y+65,('174 more, including U' if num==51 else '395 more'),20,600,'start',blue)
    C.label(728,y+90,'via the interior',20,400,'start',blue)
C.line(507,248,982,248,light,1.5,stroke_dasharray='3 5')
C.label(745,458,'No path joins the two groups.',22,600,'middle')
C.save('inward')
