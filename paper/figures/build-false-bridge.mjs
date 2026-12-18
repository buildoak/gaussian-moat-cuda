// Figure 53. One composite between two isolated primes in the recorded K40 geometry.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,blue,red,gray,text,mid,path,dot,line,write} from './build.mjs';

const Z=[175926686,836802521], P=[-1,5], Q=[5,-1], O=[0,0];
const norm=([x,y])=>BigInt(Z[0]+x)**2n+BigInt(Z[1]+y)**2n;
const dist=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
const N=norm(O);
assert.equal(N,9046733n*80823503689n);
assert.equal((N-1n)/4n,182797164499724509n);
assert.deepEqual([dist(P,O),dist(O,Q),dist(P,Q)],[26,26,72]);
function power(a,d,n){
  let x=1n;
  for(;d;d>>=1n,a=a*a%n)if(d&1n)x=x*a%n;
  return x;
}
function strong(n,a){
  let d=n-1n;
  while(!(d&1n))d>>=1n;
  if(power(a,d,n)===1n)return true;
  for(;d<n-1n;d<<=1n)if(power(a,d,n)===n-1n)return true;
  return false;
}
for(let d=2n;d<=10000n;d++)assert.notEqual(N%d,0n);
for(const p of [P,Q])
  for(const a of [2n,3n,5n,7n,11n,13n,17n,19n,23n,29n,31n,37n])assert(strong(norm(p),a));
assert(strong(N,2n));
assert.equal(power(2n,(N-1n)/2n,N),N-1n);
let h=N;
for(const c of [0x45d9f3b3335b369n,0x3335b36945d9f3bn])h=BigInt.asUintN(64,(h^(h>>32n))*c);
const key=Number((h^(h>>32n))&0x3ffffn);
const src=new URL('../../tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh',import.meta.url);
const tables=Array.from(readFileSync(src,'utf8').matchAll(/=\s*\{([\d\s,]+)\}/g),
                        t=>t[1].match(/\d+/g)).filter(a=>a.length===262144);
assert.equal(tables.length,1);
assert.equal(key,70807);
assert.equal(tables[0][key],'491');
assert(!strong(N,491n));
const spots=[], pass=[];
for(let a=-8;a<=12;a++)for(let b=-8;b<=12;b++){
  const u=[a,b];
  if([O,P,Q].every(z=>dist(z,u)>40))continue;
  spots.push(u);
  const n=norm(u);
  assert(n>855000001n**2n&&n<855262145n**2n);
  if(power(2n,n-1n,n)===1n)pass.push(u);
}
assert.equal(spots.length,256);
assert.deepEqual(pass,[P,O,Q]);

const xy=([a,b])=>[173+18*a,244-18*b], radius=Math.sqrt(40)*18;
let s='';
for(const p of [P,Q])s+=dot(xy(p),radius,'#F0F6F6');
for(const p of [P,Q])s+=dot(xy(p),radius,'none','#82AEAB',1.6);
s+=dot(xy(O),radius,'none',gray,1.6).replace('<circle','<circle stroke-dasharray="5 6"');
for(const p of spots)s+=dot(xy(p),2.4,'#95A8B0');
s+=line(xy(P),xy(O),red,4,'7 6')+line(xy(Q),xy(O),red,4,'7 6');
for(const p of [P,Q])s+=dot(xy(p),9,green,'white',2);
s+=path('M173 232 L185 244 L173 256 L161 244 Z','white',2,'',red);
s+=path('M32 74 L53 74 L141 148',green,1.6)+mid(23,80,'P',22,green,700);
s+=path('M368 363 L355 363 L274 272',green,1.6)+mid(380,371,'Q',22,green,700);
s+=path('M33 347 L49 347 L161 253',red,1.6)+mid(22,354,'Z',22,red,700);
s+=line([417,13],[417,387],'#CBDBE1',1.5);
s+=text(450,39,'Could I get from P to Q?',26,ink,'start',700);
s+=text(450,80,'Directly, I need 6² + 6² = 72. The limit is 40.',22);
s+=text(450,111,'Via Z, each jump needs only 1² + 5² = 26.',22);
s+=line([450,138],[985,138],'#CBDBE1',1.6);
s+=text(450,176,'Is Z a Gaussian prime?',24,ink,'start',700);
s+=text(450,217,'Prime divisors up to 10,000',21)+text(975,217,'None',21,blue,'end',700);
s+=text(450,254,'Strong test with base 2',21)+text(975,254,'Pass',21,blue,'end',700);
s+=text(450,291,'Slot 70,807 gives base 491',21)+text(975,291,'Fail',21,red,'end',700);
s+=line([450,315],[985,315],'#CBDBE1',1.6);
s+=text(450,357,'P and Q are both isolated.',24,green,'start',700);
write('false-bridge.svg',1000,393,'One composite connects two isolated primes',
  'Centred on Z. P is one unit west and five north. Q is five east and one south. The disks of squared radius forty cover 256 grid points. Only P and Q are primes. The dashed red jumps would be possible if the sieve stopped after the first witness.',s);
