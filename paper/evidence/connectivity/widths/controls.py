# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
import subprocess,json,math,collections,tempfile,hashlib,time,random
from functools import cache
from pathlib import Path
T=time.monotonic()
BASE=(2,3,5,7,11,13,17,19,23,29,31,37)
@cache
def prime(n):
    assert 0<=n<2**60
    if n<2:return False
    if n<=1_000_000:return all(n%d for d in range(2,math.isqrt(n)+1))
    if any(n%b==0 for b in BASE): return False
    d=n-1;s=0
    while d%2==0:d//=2;s+=1
    for a in BASE:
        x=pow(a,d,n)
        if x==1 or x==n-1:continue
        for _ in range(s-1):
            x=x*x%n
            if x==n-1:break
        else:return False
    return True
def run(r,w,xb,xe,slab=8,jobs=2,extra=(),ok=True):
    p=subprocess.run(['./starts','--inner',str(r),'--outer',str(r+w),'--x-begin',str(xb),'--x-end',str(xe),'--slab',str(slab),'--jobs',str(jobs),*map(str,extra)],capture_output=True,timeout=25)
    if not ok:
        assert p.returncode and not p.stdout
        return
    assert p.returncode==0,p.stderr
    return json.loads(p.stdout)
def geom(r,w,xb,xe):
    points=set()
    lattice=0
    for x in range(xb,xe):
        lo=max(x,math.isqrt(max(0,r*r-x*x-1))+1)
        hi=math.isqrt((r+w)**2-x*x)
        for y in range(lo,hi+1):
            lattice+=1
            if (x==0 and y%4==3 and prime(y)) or (x>0 and prime(x*x+y*y)):points.add((x,y))
    return points,lattice
deltas=[(x,y) for x in range(-6,7) for y in range(-6,7) if 0<x*x+y*y<=36]
def norm(p):return p[0]**2+p[1]**2
def enumerate_graph(r,w,points):
    inner={p for p in points if norm(p)<=(r+6)**2}
    outer={p for p in points if norm(p)>=(r+w-6)**2}
    unseen=points.copy()
    edges=0;components=0
    bins=collections.defaultdict(list); cross=[]; best=None
    while unseen:
        first=unseen.pop()
        members={first}
        todo=[first]
        components+=1
        while todo:
            x,y=todo.pop()
            for a,b in deltas:
                v=(x+a,y+b)
                if v in points:edges+=1
                if v in unseen:unseen.remove(v);members.add(v);todo.append(v)
        starts=members&inner
        if not starts:continue
        top=max(members,key=lambda p:(norm(p),-p[0]))
        if not best or (norm(top),-top[0])>(norm(best),-best[0]): best=top
        bins[math.isqrt(norm(top))].append(len(starts))
        if members&outer:cross.append(starts)
    summary={'lattice_sites':None,'vertices':len(points),'edges':edges//2,'components':components,
             'inner_sites':len(inner),'outer_sites':len(outer),'inner_components':sum(map(len,bins.values())),
             'crossing_components':len(cross),'successful_starts':sum(map(len,cross)),
             'sum_x':sum(p[0] for p in points),'sum_y':sum(p[1] for p in points),
             'mixed_moment_mod2_64':sum((x*x+1)*(y*y+1) for x,y in points)%2**64,
             'max_inner_connected_norm_sq':norm(best) if best else 0,'farthest':list(best) if best else None,
             'source_bins_floor_radius_components_starts_largest':[[n,len(a),sum(a),max(a)] for n,a in sorted(bins.items())]}
    return summary,cross
def checks(r,widths,xb=0,xe=None):
    full=xe is None
    bouts=[]; merge=None
    for w in widths:
        end=math.isqrt((r+w)**2//2)+1 if full else xe
        pts,lattice=geom(r,w,xb,end)
        expected,cross=enumerate_graph(r,w,pts)
        expected['lattice_sites']=lattice
        got=run(r,w,xb,end)
        for k,v in expected.items():assert got[k]==v,(r,w,xb,end,k,v,got[k])
        if bouts:
            last=bouts[-1][-1]
            if any(sum(bool(c&old) for old in last)>1 for c in cross) and not merge:
                merge=[bouts[-1][0],w,len(last),len(cross)]
            assert set().union(*cross)<=set().union(*last)
        bouts.append((w,got,cross))
    big=bouts[-1][1]
    for w,g,cross in bouts:
        b=[z for z in big['source_bins_floor_radius_components_starts_largest'] if z[0]>=r+w-6]
        assert sum(z[2] for z in b)==g['successful_starts']
        if r+w>=big['stable_from_outer']:assert sum(z[1] for z in b)==g['crossing_components']
    print(json.dumps(dict(inner=r,x_begin=xb,x_end=xe,widths=list(widths),last_vertices=big['vertices'],last_starts=big['inner_sites'],results=[[w,g['successful_starts'],g['crossing_components']] for w,g,c in bouts],merge=merge)),flush=True)
    return merge
def seams(r,w,x0,x1):
    with tempfile.TemporaryDirectory(dir='.') as tmp:
        extra=[]; prefix=Path(tmp)
        n=5
        for i in range(n):
            lo=x0+(x1-x0)*i//n; hi=x0+(x1-x0)*(i+1)//n
            path=prefix/f'slice{i}.bin'
            run(r,w,lo,hi,11,3,('--save',path))
            extra+=['--merge',path]
        same=run(r,w,x0,x1,6,1)
        assert same==run(r,w,x0,x1,16,4,extra)
        assert same==run(r,w,x0,x1,128,4)
        run(r,w,x0,x1,12,3,extra[:-2],ok=False)
        run(r,w,x0,x1,12,3,extra[2:]+extra[:2],ok=False)
        f=extra[1]
        b=bytearray(f.read_bytes());b[80]^=1;f.write_bytes(b)
        run(r,w,x0,x1,12,3,extra,ok=False)
        print(f'{r}/{w} seam replay, worker/slab variation, missing/order/corruption guards PASS',flush=True)
if __name__=='__main__':
    checks(7,[13,14,22,29,44])
    checks(101,[13,16,27,45,70])
    checks(512,[13,22,61])
    checks(80000000,[13,14,16,19,22,29,43,60,88,126,211,324],0,192)
    checks(80000000,[13,16,70,114],6707306,6707442)
    found=False
    for x in range(0,10000,256):
        if checks(80000000,range(13,24),x,x+256):
            found=True
            break
    assert found,'need merge control'
    seams(101,100,0,math.isqrt(201*201//2)+1)
    seams(80000000,822,0,320)
    print('CONTROLS_PASS',round(time.monotonic()-T,3))
