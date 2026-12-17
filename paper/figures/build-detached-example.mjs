// Paper figure. Run with Node from any directory, using only the SVG helpers.
import assert from 'node:assert/strict';
import {ink,green,gray,blue,red,text,mid,dot,line,path,write} from './build.mjs';

const K=4, limit=2, inner=46, outer=58;
const origin=[0,0];
const norm=([x,y])=>x*x+y*y;
const distance2=([x,y],[a,b])=>norm([x-a,y-b]);
function prime(n) {
  if(n<2) return false;
  for(let d=2; d*d<=n; d++) if(n%d===0) return false;
  return true;
}
const gaussian=([a,b])=>a===0 ? b%4===3 && prime(b) : prime(norm([a,b]));
const vertices=[origin];
for(let b=1; b<=outer; b++) for(let a=0; a<=b; a++) {
  const p=[a,b];
  if(norm(p)<=outer**2 && gaussian(p)) vertices.push(p);
}
const shell=vertices.filter(p=>norm(p)>=inner**2);
assert.equal(vertices.length,242);
assert.equal(shell.length,79);

// All pairs, including axis primes and the origin. Reachability is independent
// of the hand-picked witness. Every edge in the reached component is drawn.
const reached=new Set([origin]);
for(const p of reached) for(const q of vertices) {
  if(p!==q && distance2(p,q)<=K) reached.add(q);
}
const component=[...reached];
const edges=component.flatMap((p,i)=>component.slice(i+1)
  .filter(q=>distance2(p,q)<=K).map(q=>[p,q]));
const maximum=Math.max(...component.map(norm));
const [tip]=component.filter(p=>norm(p)===maximum);
assert.equal(reached.size,93);
assert.equal(edges.length,124);
assert.equal(maximum,2053);
assert.deepEqual(component.filter(p=>norm(p)===maximum),[[17,42]]);
assert(maximum<inner**2);

// Check closure independently of the radius cutoff. Fold each possible
// lattice neighbour in the plane back into the octant by sign and swap.
const jumps=[];
for(let i=-limit;i<=limit;i++) for(let j=-limit;j<=limit;j++)
  if(0<norm([i,j]) && norm([i,j])<=K) jumps.push([i,j]);
assert.equal(jumps.length,12);
const keys=new Set(component.map(String));
for(const [a,b] of reached) for(const [i,j] of jumps) {
  const q=[Math.abs(a+i),Math.abs(b+j)].sort((x,y)=>x-y);
  if(gaussian(q)) assert(keys.has(String(q)));
}

const witness=[[19,44],[19,46],[20,47],[20,49],[20,51],[20,53]];
const first=witness[0], last=witness.at(-1);
const isWitness=p=>witness.some(q=>distance2(p,q)===0);
assert.equal(shell.filter(isWitness).length,6);
assert.deepEqual(witness.map(norm),[2297,2477,2609,2801,3001,3209]);
assert.deepEqual(witness.filter(p=>norm(p)<=(inner+limit)**2),[first]);
assert.deepEqual(witness.filter(p=>norm(p)>=(outer-limit)**2),[last]);
assert.deepEqual(witness.slice(1).map((p,i)=>distance2(p,witness[i])),[4,2,4,4,4]);
const pairs=component.flatMap(p=>shell.map(q=>[p,q]));
const gap=Math.min(...pairs.map(([p,q])=>distance2(p,q)));
assert.equal(gap,8);
assert.deepEqual(pairs.filter(([p,q])=>distance2(p,q)===gap),
  [[tip,[15,44]],[tip,first]]);

const n=x=>+x.toFixed(3);
const left=([a,b])=>[n(38+6.65*a),n(401-6.65*b)];
const right=([a,b])=>[420+24*(a-14),385-24*(b-40)];
const bands=[
  [inner,inner+limit,green,'#D9EEE8'],
  [outer-limit,outer,blue,'#DCE8F7']
];
function arc(xy,r,reverse=false) {
  const radius=n(xy([r,0])[0]-xy(origin)[0]);
  const start=xy([0,r]), end=xy([r/Math.SQRT2,r/Math.SQRT2]);
  return `${reverse?end:start} A${radius},${radius} 0 0 ${reverse?0:1} ${reverse?start:end}`;
}
function collars(xy) {
  let s='';
  for(const [lo,hi,color,tint] of bands) {
    s+=path(`M${arc(xy,hi)} L${arc(xy,lo,true)} Z`,'none',0,'',tint);
    s+=path('M'+arc(xy,lo)+' M'+arc(xy,hi),color,1.4);
  }
  return s;
}
const square=([x,y],h)=>path(`M${x-h},${y-h}h${2*h}v${2*h}h${-2*h}Z`,'white',1.3,'',red);
const visible=([a,b])=>a>=14 && a<=24 && b>=40 && b<=55;
function plot(xy,zoom) {
  let s='';
  for(const p of vertices) if(!reached.has(p) && !isWitness(p) && (!zoom || visible(p)))
    s+=dot(xy(p),zoom?4:2.25,'white','#879AA6',zoom?1.7:1.15);
  for(const [p,q] of edges) if(!zoom || (visible(p)&&visible(q)))
    s+=line(xy(p),xy(q),green,zoom?3.5:1.9);
  for(const p of reached) if(p!==origin && (!zoom || visible(p)))
    s+=dot(xy(p),zoom?7:3.6,green,'white',zoom?1.3:0.65);
  s+=path('M'+witness.map(xy).join(' L'),red,zoom?4:2.7);
  for(const p of witness) s+=square(xy(p),zoom?7.5:4.3);
  return s;
}

let s=collars(left);
s+=line(left(origin),left([0,58]),gray,1.5);
s+=line(left(origin),left([58/Math.SQRT2,58/Math.SQRT2]),gray,1.5);
s+=plot(left,false)+dot(left(origin),5,'white',ink,2);
s+=text(53,411,'Origin',19,ink);
for(const [r,label,color] of [[57,'O',blue],[47,'I',green]])
  s+=mid(17,left([0,r])[1]+7,label,20,color,700);
const [u,v]=left([13.5,55.5]);
s+=path(`M${u},${v}h73.15v106.4h-73.15Z`,ink,1.65,'5 4');
s+=text(232,23,'0 ≤ a ≤ b',19,ink)+text(232,48,'r = |a + bi|',19,ink);
s+=text(231,248,'K = 4',21,ink,'start',700);
s+=dot([219,268],9,'none',green,1.8)+text(237,274,'Jump limit 2',19);
s+=dot([164,315],6,green)+text(181,321,'92 reachable primes',19,green,'start',700);
s+=square([164,349],7.5)+text(181,355,'Path of 6 primes',19,red,'start',700);
s+=dot([164,383],4,'white','#879AA6',1.7)+text(181,389,'Other primes',19,gray);

s+='<clipPath id="detail"><rect x="408" y="13" width="264" height="384"/></clipPath>';
s+='<g clip-path="url(#detail)">'+collars(right)+'</g>';
for(let a=14;a<=24;a++) {
  s+=line(right([a,39.5]),right([a,55.5]),'#C7D5DD',1);
  if(a%2===0) s+=mid(right([a,40])[0],419,a,18);
}
for(let b=40;b<=55;b++) {
  s+=line(right([13.5,b]),right([24.5,b]),'#C7D5DD',1);
  if(b%2===0) s+=text(399,right([14,b])[1]+6,b,18,ink,'end');
}
s+=text(685,419,'a',19,ink,'start',700)+mid(390,25,'b',19,ink,700);
s+=dot(right(tip),48,'none',green,1.8);
s+=line(right(tip),right(first),ink,2.2,'6 5');
s+=plot(right,true);

s+=line([574,73],[691,73],blue,1.5);
s+=text(704,65,'O',20,blue,'start',700)+text(739,65,'56 ≤ r ≤ 58',20,blue,'start',700);
s+=text(704,91,'(20, 53)',19);
s+=text(704,151,'Five permitted jumps',20,red,'start',700);
s+=text(704,177,'Lengths 2, √2, 2, 2, 2',19);
s+=path('M551,289 L612,256 H691',green,1.5);
s+=text(704,249,'I',20,green,'start',700)+text(739,249,'46 ≤ r ≤ 48',20,green,'start',700);
s+=text(704,275,'(19, 44)',19);
s+=path('M522,313 L562,326 H691',ink,1.5);
s+=text(704,332,'2² + 2² = 8 > 4',20,ink,'start',700);
s+=path('M504,343 L565,377 H691',green,1.5);
s+=text(704,373,'Farthest at (17, 42)',19,green,'start',700);
s+=text(704,400,'r² = 2053 < 46²',19);

write('detached-example.svg',940,430,'An annular crossing beyond the reach of the origin',
  'At K = 4, the origin reaches 92 Gaussian primes in this octant. Its farthest prime is (17, 42). The circle in the detail shows one jump from there. The dashed segment to (19, 44) is too long. The six squares form a path from the inner to the outer collar.',s);
