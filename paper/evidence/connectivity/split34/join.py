"""Join two partial source-census states by seam ordinal. Run on Linux, little endian."""
import hashlib,json,struct,sys,time
from array import array
from pathlib import Path
from math import isqrt

def need(cond,what):
    if not cond:raise ValueError(what)
def digest(data):return hashlib.sha256(data).hexdigest()
HEAD=struct.Struct('<8s8I10Q')
ROOT=struct.Struct('<QQIII')
FIELDS=['tiles','shell_primes','inner_primes','source_primes','source_components','max_norm_sq','a','b','meets_outer']
class Side:
    def __init__(self,path,dir):
        self.path=Path(path)
        self.raw=self.path.read_bytes()
        self.sha=digest(self.raw)
        magic,d,r,k,end,lo,hi,n,p,t,*vals=HEAD.unpack_from(self.raw)
        need(magic==b'GM34CUT1' and d==dir and 478<=r<=24289458 and 0<k<=end and 0<=lo<=hi<=100000,'header')
        need(n<=p<=192*(hi-lo+1) and HEAD.size+n*ROOT.size+(p+hi-lo+1)*4==len(self.raw),'length')
        self.meta=r,k,end,lo,hi,t
        self.header=dict(zip(FIELDS,vals))
        need(vals[-1] in (0,1),'closed mark')
        self.header['meets_outer']=bool(vals[-1])
        self.n,self.p=n,p
        self.groups=memoryview(self.raw)[HEAD.size:HEAD.size+n*ROOT.size]
        self.rows=memoryview(self.raw)[HEAD.size+n*ROOT.size:].cast('I')
        need(vals[2]==(60 if dir==1 else 0),'inner collar')
        if dir==2:need(not any(vals[3:]),'right has no sources')
        need(0<vals[0]<t and vals[3]<=vals[1],'counts')
        j=json.loads(self.path.with_name('census.json').read_bytes())
        need(j['schema']=='partial34-v1' and j['summary']==self.header and j['k_sq']==34 and
             j['r_inner']==101 and j['r_outer']==r and j['prefix']==dict(strict_inner=634,collar=60,reached=694),'census record')
        self.record=j
    def rows_at_seam(self):
        i=0
        seen=bytearray(self.n)
        for _ in range(self.meta[3],self.meta[4]+1):
            n=self.rows[i]
            need(0<=n<=192,'local port count')
            ports=self.rows[i+1:i+1+n]
            need(len(ports)==n,'row count')
            for x in ports:
                need(x<self.n,'contact index')
                seen[x]=1
            i+=1+n
            yield ports
        need(i==len(self.rows) and all(seen),'unreferenced root or trailing bytes')

def merge(left,right):
    start=time.monotonic()
    need(sys.byteorder=='little' and array('i').itemsize==4,'platform')
    a,b=Side(left,1),Side(right,2)
    need(a.meta==b.meta and a.p==b.p,'incompatible frontiers')
    r,k,end,lo,hi,tiles=a.meta
    need(a.header['tiles']+b.header['tiles']==tiles,'tile coverage')
    count=a.n+b.n
    parent=array('i',[-1])*count
    def root(i):
        while parent[i]>=0:
            u=parent[i]
            if parent[u]>=0:parent[i]=parent[u]
            i=u
        return i
    unions=0
    for l,h in zip(a.rows_at_seam(),b.rows_at_seam(),strict=True):
        need(len(l)==len(h),'seam row mismatch')
        for p,q in zip(l,h):
            i,j=root(p),root(q+a.n)
            if i==j:continue
            if parent[j]<parent[i]:i,j=j,i
            parent[i]+=parent[j]
            parent[j]=i
            unions+=1
    border=r*r+34-isqrt(4*34*r*r)
    marks=bytearray(count)
    owned=array('Q',[0])*count
    peak=array('Q',[0])*count
    ca=array('I',[0])*count
    cb=array('I',[0])*count
    for side,offset in ((a,0),(b,a.n)):
        mass=0
        for i,(weight,z,x,y,bits) in enumerate(ROOT.iter_unpack(side.groups)):
            need(bits<4 and (offset==0 or side is a or not (bits&1)),'flags')
            if side is b:need((bits&1)==0,'right source')
            need((not weight and z==x==y==0) or (weight and 0<=x<=y<=r and 101**2<=z==x*x+y*y<=r*r),'local peak')
            j=root(i+offset)
            marks[j]|=bits;owned[j]+=weight;mass+=weight
            if z>peak[j] or z==peak[j] and (x,y)>(ca[j],cb[j]):peak[j],ca[j],cb[j]=z,x,y
        need(mass+side.header['source_primes']<=side.header['shell_primes'],'weight exceeds total')
    t=a.header.copy()
    t.update(tiles=tiles,shell_primes=t['shell_primes']+b.header['shell_primes'])
    far=t['max_norm_sq'],t['a'],t['b']
    open_sources=0
    for i,par in enumerate(parent):
        if par>=0:continue
        need(owned[i]>0 and bool(marks[i]&2)==(peak[i]>=border),'invalid retired root')
        if marks[i]&1:
            open_sources+=1
            t['source_components']+=1;t['source_primes']+=owned[i]
            t['meets_outer']|=bool(marks[i]&2)
            far=max(far,(peak[i],ca[i],cb[i]))
    t['max_norm_sq'],t['a'],t['b']=far
    need(t['source_components']>0 and 60<=t['source_primes']<=t['shell_primes'] and
         far[0]==far[1]**2+far[2]**2 and t['meets_outer']==(far[0]>=border),'source result')
    return dict(outer=r,cut=k,last_column=end,lo=lo,hi=hi,interface_ports=a.p,local_roots=[a.n,b.n],
        bytes=[len(a.raw),len(b.raw)],digests=[a.sha,b.sha],seam_unions=unions,seam_sources=open_sources,
        summary=t,elapsed_s=time.monotonic()-start)
if __name__=='__main__':
    print(json.dumps(merge(*sys.argv[1:]),indent=2))
