"""Independent review of both walks, their claimed intersections and the other witnesses."""
from pathlib import Path
from hashlib import sha256
import csv,sys
def require(cond):
    if not cond:raise ValueError('walk or intersection mismatch')
def prime(n):
    require(2**52<n<2**53 and n%2)
    d=n-1;s=0
    while not d&1:s+=1;d//=2
    for a in (2,325,9375,28178,450775,9780504,1795265022):
        z=pow(a,d,n)
        if z in (1,n-1):continue
        for _ in range(s-1):
            z=pow(z,2,n)
            if z==n-1:break
        else:return False
    return True
def read(p):
    values=[tuple(map(int,line.split())) for line in Path(p).read_text().splitlines()]
    require(len(values)==len(set(values)))
    for x,y in values:
        n=x*x+y*y
        require(0<=x<=y and 80000000**2<=n<=80015787**2 and prime(n))
    require(sum(x*x for x in values[0])<=80000006**2 and values[-1]==(6707370,79734161))
    require(all(0<(x-a)**2+(y-b)**2<=36 for (x,y),(a,b) in zip(values,values[1:])))
    return values
def edges(path):return list(zip(path,path[1:]))
def undirected(e):return tuple(sorted(e))
def verify():
    A=read('A.xy'); B=read('B.xy')
    require(A[0]!=B[0])
    points=set(A)&set(B)
    common=set(map(undirected,edges(A)))&set(map(undirected,edges(B)))
    cuts=[]
    for q in csv.DictReader(open('required-edges.tsv'),delimiter='\t'):
        a,b,c,d,j=map(int,q.values())
        require(j==(a-c)**2+(b-d)**2)
        cuts.append(((a,b),(c,d)))
    interior=[tuple(map(int,r.values())) for r in csv.DictReader(open('required-interior.tsv'),delimiter='\t')]
    require(len(cuts)==len(common) and set(map(undirected,cuts))==common)
    require(len(interior)+1==len(points) and set(interior)==points-{A[-1]})
    def audit(p):
        require([w for w in p if w in points]==interior+[A[-1]])
        require([e for e in edges(p) if undirected(e) in common]==cuts)
    audit(A);audit(B);audit(read('walk.xy'))
    here=Path(sys.argv[1])
    data=(here/'80015787.walks').read_bytes()
    require(sha256(data).hexdigest()=='5dc26c797859c830d2c6a26d72e1b156b94776ffc6486b37341bb0654586f64f')
    entries=list(csv.DictReader((here/'80015787.starts.tsv').open(),delimiter='\t'))
    for row in entries:
        x,y,n,count,off=map(int,row.values())
        path=[(x,y)]
        for c in data[off:off+count]:
            x+=c//13-6;y+=c%13-6;path.append((x,y))
        audit(path)
    print('INTERSECTION_PASS',len(A)-1,len(B)-1,len(points),len(common),'other walks',1+len(entries))
if __name__=='__main__':verify()
