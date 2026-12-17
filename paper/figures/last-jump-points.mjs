import fs from 'node:fs';
import assert from 'node:assert/strict';
const cert=process.argv[2]?JSON.parse(fs.readFileSync(process.argv[2],"utf8")):null;
const walk=cert?.path.map(({a,b})=>[a,b]);
const P=[6707371,79734156],T=[6707370,79734161],C=[P[0],P[1]+6];
const norm=([a,b])=>a*a+b*b;
const sub=([a,b],[c,d])=>[a-c,b-d],add=([a,b],[c,d])=>[a+c,b+d];
const dist=(p,q)=>norm(sub(p,q));
const pmod=(a,k,n)=>{
 let r=1n;
 while(k>0n){
 if(k&1n)r=r*a%n;
 a=a*a%n;
 k>>=1n;
 }
 return r;
};
function prime(u){
 if(u%2===0)return u===2;
 if(u<2)return false;
 const n=BigInt(u);
 let d=n-1n;
 while(d%2n===0n)d/=2n;
 for(const a of [2n,325n,9375n,28178n,450775n,9780504n,1795265022n]){
 if(a%n===0n)continue;
 let t=pmod(a,d,n),v=d;
 if(t===1n)continue;
 while(t!==n-1n&&v<n-1n){t=t*t%n;v*=2n}
 if(t!==n-1n)return false;
 }
 return true;
}
const sites=[];
for(let y=-7;y<=12;y++)for(let x=-8;x<=7;x++){
 const q=add(P,[x,y]);
 sites.push({x,y,n:norm(q),prime:prime(norm(q)),a:dist(q,P),b:dist(q,T)});
}
export {cert,walk,P,T,C,norm,sub,dist,prime,sites};
const A=80015781,B=80015782,K=36;
const aSites=sites.filter(s=>s.a>0&&s.a<=K),bSites=sites.filter(s=>s.b>0&&s.b<=K);
const toPair=s=>[s.x,s.y];
assert.equal(aSites.length,112);assert.equal(bSites.length,112);
assert.deepEqual(aSites.filter(s=>s.prime).map(toPair),[[-3,-3],[3,-1],[-1,5]]);
assert.deepEqual(bSites.filter(s=>s.prime).map(toPair),[[0,0]]);
assert.deepEqual(aSites.filter(s=>s.n>=A*A).map(toPair),[[-3,5],[-2,5],[-1,5],[0,5],[1,5],[2,5],[3,5],[0,6]]);
assert.deepEqual(aSites.filter(s=>s.n>=A*A&&s.prime).map(toPair),[[-1,5]]);
assert.deepEqual(aSites.filter(s=>s.n>=B*B).map(toPair),[[0,6]]);
assert.equal(norm(T)-A*A,33650860);
assert.equal(B*B-norm(T),126380703);
assert.equal(norm(C),6402525415573885);
assert.equal(norm(C),5*1280505083114777);
assert.equal(dist(P,T),26);assert.equal(dist(P,C),36);
assert(sites.every(s=>Number.isSafeInteger(s.n)));
if(cert){
 assert.deepEqual([cert.r_inner,cert.r_outer,cert.k_sq,walk.length],[80000000,80015787,36,10333]);
 assert.deepEqual(walk.slice(-4).map(q=>sub(q,P)),[[-7,-5],[-3,-3],[0,0],[-1,5]]);
 assert.equal(new Set(walk.map(String)).size,10333);
 assert(norm(walk[0])<=80000006**2);
 for(const [i,q] of walk.entries()){
   assert(q[0]>0&&q[0]<=q[1]&&Number.isSafeInteger(norm(q)));
   assert(norm(q)>=80000000**2 && norm(q)<=80015787**2 && prime(norm(q)));
   assert(i===0 || dist(q,walk[i-1])<=36);
 }
 assert(walk.slice(0,-1).every(q=>norm(q)<A*A));
 console.log('All 10,333 certificate primes, 10,332 jumps, annular bounds, end coordinates and distinctness verified.');
}
