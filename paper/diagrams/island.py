"""Measure the radii in the island receipts and draw the outline and the walk.
Inputs in data/island are the census receipt, the folded cut, its check
and the compressed GPU walk. The drawing thins the boundary for print.
No primality tests or new graph searches are performed here.
"""
from draw import Canvas, blue, ink, gray, white, d2, norm, root
import json, math, gzip
data=root/'data'/'island'
j=json.loads((data/'primes.json').read_text())
check=json.loads((data/'checked.json').read_text())
walk=json.load(gzip.open(data/'crossing.json.gz'))
w=[(v['a'],v['b']) for v in walk['path']]
assert len(set(w))==len(w)==62636 and w[0]==tuple(j['seed'])==tuple(check['seed'])
assert walk['k_sq']==36 and (walk['r_inner'],walk['r_outer'])==(66869528,66935064)
assert all(66869528**2<=norm(p)<=66935064**2 for p in w)
assert norm(w[0])<=(66869528+6)**2 and norm(w[-1])>=(66935064-6)**2
assert all(0<d2(p,q)<=36 for p,q in zip(w,w[1:]))
assert j['isolated'] and check['result']=='SEPARATED'
assert 2*j['seed_component']-j['component_axis']==215967229
tip=(33129139,58086090)
r=math.sqrt(norm(tip))
near,far=j['nearest'],j['farthest']
assert norm(near)==j['min_norm_sq']<norm(tip)<j['max_norm_sq']==norm(far)
assert (j['x_limit']-j['right'][0],j['bottom'][1]-j['y_lo'],j['y_hi']-j['top'][1])==(7,8,8)
assert j['min_norm_sq']>36 and j['vertices']==434997656
# Each pair of bits specifies a unit step. Retain one corner per 64 steps.
head,encoded=(data/'island.cut').read_bytes().split(b'\n',1)
tag,sx,sy,count=head.split()
assert tag==b'gaussian-cut-v1' and len(encoded)*4==int(count)==check['outline_steps']
directions=((1,0),(0,1),(-1,0),(0,-1))
delta=[tuple(map(sum,zip(*(directions[(a>>(2*k))&3] for k in range(4))))) for a in range(256)]
x,y=int(sx),int(sy)
outline=[(x-.5,y-.5)]
for i,b in enumerate(encoded,1):
 dx,dy=delta[b]
 x+=dx;y+=dy
 if i%16==0: outline.append((x-.5,y-.5))
assert (x,y)==(int(sx),int(sy))
outline.append(outline[0])
# Plane coordinates are z = a + bi. The dashed circle is centred on zero.
assert w[-1]==(4747,66935058)
assert j['component_axis']==95
c=Canvas("An island of 215,967,229 Gaussian primes",1032,411,
 "Real part a increases rightwards. Imaginary part b increases upwards. "
 "The vertical line a = 0 is the imaginary axis. The pale enclosure is symmetric about it. "
 "The blue walk begins at the open point P. The dashed arc is centred on the origin far below.")
c.svg.append('<g transform="translate(16 2)">')
k=.00236
cx=365
def proj(p):
 return (cx+p[0]*k,58+(66960021-p[1])*k)
def thin(points,threshold):
 result=[points[0]]
 for p in points:
  if d2(p,result[-1])>threshold**2: result.append(p)
 if result[-1]!=points[-1]:result.append(points[-1])
 return result
simple=thin(outline,126)
for sign in (-1,1):
 c.path([proj((sign*x,y)) for x,y in simple], '#718795',.9,'#e1eaef',fill_rule='evenodd')
c.line(cx,35,cx,361,gray,1.5,stroke_dasharray='6 4')
c.path([(cx-6,46),(cx,34),(cx+6,46)], gray,2)
c.label(cx,24,"Imaginary axis (a = 0)",22,700,"middle")
c.line(102,348,102,55,gray,1.2)

c.label(102,40,"b",21,600,"middle")
for val in [66940000,66900000,66860000]:
 y=proj((0,val))[1]
 c.line(96,y,102,y,gray,1.5)
 c.line(103,y,cx,y,'#9baab6',1,stroke_dasharray='3 4')
 c.line(cx-5,y,cx+5,y,gray,1.6)
 c.label(89,y+6,f"{val:,}".replace(","," "),18,400,"end",ink)
c.line(102,361,624,361,gray,1.4)
c.path([(613,356),(624,361),(613,366)],gray,1.9)
c.label(636,366,"a",21,600)
for d in [-100000,-50000,0,50000,100000]:
 x=proj((d,0))[0]
 c.line(x,361,x,368,gray,1.6)
 c.label(x,391,f"{d:,}".replace(","," ").replace("-","−"),18,400,"middle")
arc=[proj((x,math.sqrt(r*r-x*x))) for x in range(-110000,110001,1000)]
c.path(arc,ink,2.2,stroke_dasharray="9 6")
c.path([proj(p) for p in thin(w,80)],blue,4.4)
def coord(p):return '('+format(p[0],',').replace(',',' ')+', '+format(p[1],',').replace(',',' ')+')'
def item(y,title,detail,col=ink):
 c.label(663,y,title,22,700,color=col)
 c.label(663,y+27,detail,21,color=col)
x,y=proj(far)
c.line(x,y,634,y,gray,1.7);c.dot(x,y,5.5,ink)
item(51,"Farthest island prime","radius 66 960 021")
x,y=proj(w[-1]);c.dot(x,y,6.2,blue)
c.path([(x,y),(590,y),(634,128)],blue,1.7)
item(118,"End of the crossing",coord(w[-1]),blue)
x,y=proj(w[0]);c.dot(x,y,6.5,white,blue,3.6)
c.path([(x+7,y),(x+70,198),(634,198)],blue,1.7)
item(192,"First prime P",coord(w[0]),blue)
c.line(628,y,644,y,ink,2.1,stroke_dasharray="9 6")
item(265,"Limit from zero","radius 66 869 527")
x,y=proj(near); c.dot(x,y,5.5,ink)
c.line(x+4,y,634,y,gray,1.7)
item(331,"Nearest island prime","radius 66 845 912")
c.svg.append('</g>')
c.save('island-crossing')
print('Checked endpoints, radii and 62,635 jump lengths. Read enclosure and census including 95 axis primes.')
