// Figure 54. Same integer as on the previous page, far away from that drawing.
import assert from 'node:assert/strict';
import {ink,green,blue,red,gray,text,mid,path,dot,line,write} from './build.mjs';

const centre=[280907479,807638314], O=[0,0], A=[-2,-4];
const norm=([x,y])=>BigInt(centre[0]+x)**2n+BigInt(centre[1]+y)**2n;
const dist=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
function power(a,d,n){
  let x=1n;
  for(;d;d>>=1n,a=a*a%n)if(d&1n)x=x*a%n;
  return x;
}
const bases=[2n,3n,5n,7n,11n,13n,17n,19n,23n,29n,31n,37n];
function prime(n){
  assert(n>37n && n<2n**64n && n%2n);
  let d=n-1n;
  while(!(d&1n))d>>=1n;
  return bases.every(a=>{
    if(power(a,d,n)===1n)return true;
    for(let e=d;e<n-1n;e<<=1n)if(power(a,e,n)===n-1n)return true;
    return false;
  });
}

assert.equal(norm(O),9046733n*80823503689n);
assert(!prime(norm(O)));
const queue=[O], seen=new Set(), real=[], rim=[];
for(const p of queue)for(let a=-6;a<=6;a++)for(let b=-6;b<=6;b++){
  const v=[p[0]+a,p[1]+b];
  if(dist(p,v)>40||seen.has(String(v)))continue;
  seen.add(String(v));
  const n=norm(v);
  assert(n>(855000001n+7n)**2n&&n<(855262145n-7n)**2n);
  if(dist(O,v)<=40)rim.push(v);
  if(power(2n,n-1n,n)!==1n || dist(O,v)===0)continue;
  assert(prime(n));
  queue.push(v);
  real.push(v);
}
assert.deepEqual([real.length,seen.size,rim.length],[205,6966,129]);
const close=real.filter(p=>dist(p,O)<=40);
assert.deepEqual(close,[A,[-2,4],[-2,6],[-1,3],[1,3],[2,6]]);
const single=close[0], group=real.filter(p=>p!==single);
assert(group.every(p=>dist(p,single)>40));
const links=[];
for(const [i,p] of group.entries())for(const q of group.slice(0,i)){
  if(dist(p,q)<=40)links.push([p,q]);
}
assert.equal(links.length,440);
const found=new Set([group[0]]);
for(const p of found)for(const q of group)if(dist(p,q)<=40)found.add(q);
assert.equal(found.size,204);
assert(close.slice(1).every(p=>close.slice(1).every(q=>dist(p,q)<=20)));

const primeDot=(z,r,c)=>dot(z,r,c,'white',Math.max(0.8,r/5));
const mistake=([x,y],r)=>path(`M${x} ${y-r} l${r} ${r} l${-r} ${r} l${-r} ${-r} Z`,'white',Math.max(0.8,r/6),'',red);
const stroke='#C9D9DC';
// At left, restrict even the lattice to a single jump disk.
const zoom=([x,y])=>[222+27*x,247-27*y];
let s='';
s+=text(10,28,'One jump from Z′',26,ink,'start',700);
s+=text(530,28,'And if we keep going?',26,ink,'start',700);
s+=line([496,8],[496,480],stroke,1.5);
s+=dot(zoom(O),Math.sqrt(40)*27,'#F3F8FA',gray,1.65);
for(const p of rim)s+=dot(zoom(p),2.4,'#91A7B1');
for(const [p,q] of links)if(close.includes(p)&&close.includes(q))s+=line(zoom(p),zoom(q),'#6599B3',2.8);
for(const p of close)s+=line(zoom(O),zoom(p),red,3.6,'7 6');
for(const p of close)s+=primeDot(zoom(p),9.5,p===single?green:blue);
s+=mistake(zoom(O),12);
s+=path('M 235 248 L 270 260 H 289',red,1.7)+text(294,267,'Z′',21,red,'start',700);
s+=path('M 154 354 L 82 371 H 60',green,1.7)+text(36,378,'A',23,green,'start',700);
s+=path('M 287 84 L 333 65 H 352',blue,1.7)+text(359,71,'One of five',20,blue,'start',700);
s+=mid(225,468,'Can A reach any of the five?',22,ink,700);
// At right the vertices are in a box of width 97 and height 130.
const map=([x,y])=>[815+3.13*x,416-3.13*y].map(n=>+n.toFixed(2));
for(const [p,q] of links)s+=line(map(p),map(q),'#81A5BE',1.5);
for(const p of group)s+=primeDot(map(p),close.includes(p)?3.7:2.9,blue);
for(const p of close)s+=line(map(O),map(p),red,1.8,'2 2');
s+=primeDot(map(single),4.8,green)+mistake(map(O),4.6);
s+=path('M 803 430 L 767 445 H 744',green,1.7)+text(737,452,'A',21,green,'end',700);
s+=path('M 809 416 H 740',red,1.7)+text(730,418,'Z′',21,red,'end',700);
s+=text(534,231,'204 primes',23,blue,'start',700);
s+=text(534,264,'440 jumps',21,ink);
s+=path('M 533 436 v 6 M 533 439 h 62.6 M 595.6 436 v 6',ink,1.8)+text(531,470,'20 units',19,ink);
write('twin.svg',1000,490,'One isolated prime and 204 others',
  'Left. Five blue primes above the composite Z prime can all reach one another. The green prime A, two left and four down, has no neighbour. Right. Every jump among the 204 primes reachable from any blue dot. Only the dashed red jumps require the false landing.',s);
