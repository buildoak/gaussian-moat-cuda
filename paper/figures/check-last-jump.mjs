import assert from 'node:assert/strict';
import {P,T,C,norm,sites,walk} from './last-jump-points.mjs';
// Independent trial division on every plotted lattice site. All input
// integers and every integer remainder lie below 2^53.
function trial(n) {
  if(n%2===0)return 2;
  if(n%3===0)return 3;
  for(let i=5;i*i<=n;i+=6){
    if(n%i===0)return i;
    if(n%(i+2)===0)return i+2;
  }
  return null;
}
const big=p=>p.map(BigInt);
const exact=([x,y])=>x*x+y*y;
const candidates=[[],[]],primes=[[],[]];
let dotCount=0,primeCount=0;
for(const {x,y,n,prime,a,b} of sites){
 const q=[BigInt(P[0]+x),BigInt(P[1]+y)];
 assert.equal(exact(q),BigInt(n));
 assert.equal(trial(n)===null,prime);
 dotCount++;primeCount+=Number(prime);
 for(const [i,p] of [P,T].entries()){
   const [u,v]=big(p),d=exact([q[0]-u,q[1]-v]);
   assert.equal(d,BigInt(i===0?a:b));
   if(d===0n||d>36n)continue;
   if(prime)primes[i].push([x,y]);
   if(i===1)continue;
   for(const j of [0,1]){
     const R=80015787n+BigInt(j);
     if(exact(q)<=(R**2n)&&exact(q)>=(R-6n)**2n)candidates[j].push([x,y]);
   }
 }
}
assert.deepEqual(candidates.map(arr=>arr.length),[8,1]);
assert.deepEqual(primes,[[[-3,-3],[3,-1],[-1,5]],[[0,0]]]);
assert.deepEqual(candidates[1],[[0,6]]);
console.log('Trial division and BigInt agreement at',dotCount,'lattice sites including',primeCount,'Gaussian primes.');
