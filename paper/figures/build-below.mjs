// The two parts of the outside within 66,294,379 of zero.
// The coordinates and the clipping rule come from below.cpp.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {ink,gray,green,blue,red,mid,text,box,line,dot,write} from './build.mjs';

const raw=readFileSync(new URL('../../verification/compare-curves/below.txt',import.meta.url));
assert.equal(createHash('sha256').update(raw).digest('hex'),
             'acb14aff1f2939e6186fcaa9ec2cb0aea0b07dd5ab9865a19ff5d1382166298a');
function prime(p){
  let [x,y]=p.map(BigInt), n=x*x+y*y;
  if(n%2n===0n)return false;
  let d=n-1n,s=0;
  while(d%2n===0n){d>>=1n;s++;}
  for(const a of [2n,3n,5n,7n,11n,13n,17n,19n,23n,29n,31n,37n]){
    let v=1n,f=a;
    for(let t=d;t;t>>=1n){if(t%2n)v=v*f%n;f=f*f%n;}
    if(v===1n||v===n-1n)continue;
    for(let i=1;i<s&&v!==n-1n;i++)v=v*v%n;
    if(v!==n-1n)return false;
  }
  return true;
}
const n=([a,b])=>a*a+b*b;
const across=([x,y],[u,v])=>(x-u)**2+(y-v)**2<=36;
const P=[39436262,53289077],Q=[39436265,53289076],Z=[39409447,53308602];
const start=p=>n(p)===n(P)||n(p)===n(Q);
const sets=[[],[]],tint='#DCE8F6',grid='#BCCDD4';
const ranges=raw.toString().trim().split('\n').map(s=>s.split(' ').map(Number));
let count=[0,0];
for(const [x,a,b] of ranges){
  const which=x<39430000?0:1;
  count[which]+=b-a+1;
  for(let y=a;y<=b;y++){
    assert(n([x,y])<=66294379**2);
    if(prime([x,y]))sets[which].push([x,y]);
  }
}
assert.deepEqual(count,[31596,548]);
assert.deepEqual(sets.map(c=>c.length),[1022,8]);
assert.deepEqual(sets[0].reduce((p,q)=>n(p)<n(q)?p:q),Z);
const extras=[[39436232,53289103],[39436232,53289105]],last=[...sets[1],...extras];
assert(extras.every(p=>prime(p)&&n(p)>66294379**2));
assert.deepEqual(sets[1].slice(-2),[P,Q]);
const isolated=last.find(p=>last.every(q=>p===q||!across(p,q)));
assert.deepEqual(isolated,[39436238,53289085]);
const one=([x,y])=>[48+(x-39409430)*1.25,387-(y-53308586)*1.25];
const two=([x,y])=>[874+(x-P[0])*8.9,359-(y-P[1])*8.9];
let s=mid(249,31,'31,596 squares',25,ink,700)+mid(744,31,'Part of the other 548 squares',25,ink,700);
s+=line([500,5],[500,471],grid,1.4);
for(const [x,a,b] of ranges){
  let left=x<39430000;
  if(!left&&x<P[0]-39)continue;
  const h=left?1.25:8.9,[u,v]=(left?one:two)([x,b]);
  s+=box(u-h/2,v-h/2,h+.2,h*(b-a+1),tint);
}
for(const p of sets[0])s+=dot(one(p),1.66,blue);
s+=dot(one(Z),6.4,red,'white',1.6);
s+=line([68,372],[164,389],red,1.3)+text(172,395,'No jump',20,red,'start',650);
for(const [i,p] of last.entries()){
  for(let j=0;j<i;j++)if(across(p,last[j])){
    const ok=start(p)&&start(last[j]);
    s+=line(two(p),two(last[j]),ok?green:blue,ok?4.6:2.2);
  }
}
for(const p of last){
  const a=two(p);
  if(n(p)>66294379**2)s+=dot(a,5.5,'white',blue,2.6);
  else s+=dot(a,start(p)?7.9:6.2,p===isolated?red:start(p)?green:blue,'white',1.2);
}
s+=text(655,100,'Seven in this group',20,blue,'start',650)+line([645,97],[617,110],blue,1.2);
s+=text(566,320,'No jump',19,red,'start',650)+line([651,304],[660,296],red,1.4);
s+=mid(869,339,'P',22,green,700)+mid(912,351,'Q',22,green,700);
for(const [x,h,unit] of [[51,125,100],[783,89,10]]){
  s+=line([x,61],[x+h,61],gray,2);
  for(const a of [x,x+h])s+=line([a,56],[a,66],gray,2);
  s+=text(x+h+12,67,unit+' units',18,gray);
}
s+=mid(250,448,'1,022 primes',23,ink,650);
s+=mid(750,448,'8 primes',23,ink,650);
write('below.svg',1000,465,'Of 1,030 primes we want two',
  'Two windows redrawn from John Tinsman’s K = 36 region, doi:10.5281/zenodo.24600452, CC BY 4.0. We keep outside sites out to radius 66,294,379. The red prime on the left is the closest to zero. Open dots on the right are outside this radial cut. The green walk starts at P and continues through Q.',s);
