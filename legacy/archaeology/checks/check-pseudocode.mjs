// Mathematical transcription checks only: not CUDA execution or FJ64 certification.
import assert from 'node:assert/strict';

function prime(n) {
  if (n < 2) return false;
  for (let d = 2; d * d <= n; ++d) if (n % d === 0) return false;
  return true;
}
const divisors = Array.from({length: 9999}, (_, i) => i + 2).filter(prime);
const split = divisors.filter(p => p % 4 === 1).map(p => {
  let r = 1;
  while ((r * r) % p !== p - 1) ++r;
  return [p, r];
});
const inert = divisors.filter(p => p % 4 === 3);
const mod = (a, p) => ((a % p) + p) % p;
function candidates(f, axisGuard = true) {
  const c = Math.floor(Math.sqrt(f.k)), h = f.s + 2*c + 1;
  const a0 = f.a - c, b0 = f.b - c, all = [];
  for (let x = 0; x < h; ++x) {
    const a = a0 + x;
    const excluded = Array.from({length:h}, (_, y) => mod(a+b0+y, 2) === 0);
    for (const [p, r] of split) {
      const residues = new Set([mod(r*a,p),mod(-r*a,p)]);
      for (const residue of residues) {
        for (let y = mod(residue-b0,p); y < h; y += p) excluded[y] = true;
      }
    }
    if (a !== 0 || !axisGuard) for (const p of inert) if (a % p === 0) {
      for (let y = mod(-b0,p); y < h; y += p) excluded[y] = true;
    }
    for (let y = 0; y < h; ++y) if (!excluded[y]) all.push([a,b0+y]);
  }
  return all;
}
const inside = (f,a,b) => 0 <= a && a <= b && f.rin**2 <= a*a+b*b && a*a+b*b <= f.rout**2;
function evaluate(f, capacity=16384) {
  const all = candidates(f), stored = all.slice(0,capacity);
  const bitmap = stored.filter(([a,b]) => inside(f,a,b) && (a===0 ? b%4===3 && prime(b) : prime(a*a+b*b)));
  return {status:all.length>capacity?'INVALID':'VALID', raw:all.length, count:stored.length, bitmap};
}
function reference(f) {
  const c = Math.floor(Math.sqrt(f.k));
  const nmax = Math.max(Math.abs(f.a-c),Math.abs(f.a+f.s+c))**2
             + Math.max(Math.abs(f.b-c),Math.abs(f.b+f.s+c))**2;
  const p = new Uint8Array(nmax+1).fill(1); p[0]=p[1]=0;
  for(let d=2;d*d<=nmax;++d) if(p[d]) for(let m=d*d;m<=nmax;m+=d)p[m]=0;
  const result=[];
  for(let a=f.a-c;a<=f.a+f.s+c;++a)for(let b=f.b-c;b<=f.b+f.s+c;++b) {
    if(inside(f,a,b) && (a===0 ? b%4===3 && p[b] : p[a*a+b*b]))result.push([a,b]);
  }
  return result;
}
const fixtures=[
  {name:'axis-clipped',a:0,b:96,s:32,k:36,rin:101,rout:160},
  {name:'diagonal-clipped',a:80,b:80,s:32,k:40,rin:101,rout:145},
  {name:'production-sized',a:0,b:128,s:256,k:40,rin:101,rout:500},
];
for(const f of fixtures) {
  const actual=evaluate(f);
  assert.equal(actual.status,'VALID');
  assert.deepEqual(actual.bitmap,reference(f));
  console.log(JSON.stringify({fixture:f.name,rawCandidates:actual.raw,primes:actual.bitmap.length,status:'PASS'}));
}
const axis=fixtures[0];
assert(evaluate(axis).bitmap.some(([a,b])=>a===0&&b===103));
assert(!candidates(axis,false).some(([a,b])=>a===0&&b===103));
const overflow=evaluate(fixtures[2],1);
assert.equal(overflow.status,'INVALID'); assert.equal(overflow.count,1); assert(overflow.raw>1);
const near={a:0,b:0,s:16,k:36,rin:10,rout:30};
assert(reference(near).some(([a,b])=>a===1&&b===10));
assert(!evaluate(near).bitmap.some(([a,b])=>a===1&&b===10));
console.log('PASS: axis guard retains 103i; capacity-one rejects bounded partial output; unsupported near-origin counterexample reproduced.');
console.log('Scope: mathematical filtering and validity contract, with independent Eratosthenes oracle; not CUDA/FJ64/race-safety verification.');
