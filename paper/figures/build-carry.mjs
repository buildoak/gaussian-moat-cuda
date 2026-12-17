// Two possible landings one step apart, on opposite sides of 2^48.
// All comparisons on packed words use integers.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,red,gray,blue,text,mid,path,dot,box,line,write} from './build.mjs';

const X=[262199,16775166], Y=[262200,16775167], seam=65528*256, start=1024*256;
const norm=([x,y])=>x*x+y*y;
const dist=([x,y],[u,v])=>norm([x-u,y-v]);
const both=[X,Y];
const mask=(1n<<48n)-1n;
const word=([a,b],shift)=>((BigInt(norm([a,b]))>>shift)&mask)<<16n|BigInt((a%256)*256+b%256);
const old=both.map(p=>word(p,0n)), fresh=both.map(p=>word(p,2n));
assert.deepEqual(old,[18446741841061951486n,474036479n]);
assert.deepEqual(fresh,[4611685460265482238n,4611686018545891583n]);
assert(old[0]>old[1] && fresh[0]<fresh[1]);
assert.equal(norm(X)-2**48,-34067499);
assert.equal(norm(Y)-2**48,7233);
assert.deepEqual(fresh.map(w=>Number((w>>16n)*4n+1n)),both.map(norm));
const coords=both.map(([a,b])=>[a-start,b-(seam-256)]);
assert.deepEqual(coords,[[55,254],[56,255]]);
const url=new URL('../../verification/source32/wrap/pair.csv',import.meta.url);
const sites=readFileSync(url,'utf8').trim().split('\n').slice(1).map(r=>r.split(',').map(Number));
const seen=new Set();
for(const [x,y,n,d] of sites){
  assert(norm([x,y])===n && Number.isSafeInteger(n));
  assert(both.some(p=>dist(p,[x,y])<=34));
  assert(!seen.has([x,y].join()));
  seen.add([x,y].join());
  if(d)assert(d>1 && d<n && n%d===0);
}
assert.deepEqual(sites.filter(p=>!p[3]).map(p=>p.slice(0,2)),both);
for(const [x,y] of both)for(let i=-5;i<=5;++i)for(let j=-5;j<=5;++j)
  if(norm([i,j])<=34)assert(seen.has([x+i,y+j].join()));
assert.equal(seen.size,126);

// Reconstruct the complete horizontal strip by ordinary trial division.
const limit=16778000, marked=new Uint8Array(limit+1), divisors=[];
for(let d=2;d<=limit;d++)if(!marked[d]){
  divisors.push(d);
  for(let i=d*d;i<=limit;i+=d)marked[i]=1;
}
function prime(n){
  assert(n>1 && n<limit**2 && Number.isSafeInteger(n));
  for(const d of divisors){
    if(d*d>n)return true;
    if(n%d===0)return false;
  }
  return true;
}
const points=[];
for(let a=start-5;a<=start+261;a++)for(let b=seam-5;b<=seam+5;b++)
  if(prime(norm([a,b])))points.push([a,b]);
const ports=[], unseen=new Set(points);
for(const p of points){
  if(!unseen.delete(p))continue;
  const part=[p]; ports.push(part);
  for(const q of part)for(const r of unseen)
    if(dist(q,r)<=34){part.push(r);unseen.delete(r);}
}
assert.equal(points.length,114);
assert.equal(ports.length,13);
assert.deepEqual(ports[2],both);

const hair='#b7cbd1', mist='#edf3f5', mint='#d6f2ea', peach='#ffebdf', steel='#748d9d';
const num=n=>String(n).replace(/\B(?=(\d{3})+(?!\d))/g,'\u2009');
const head=(x,y,s)=>text(x,y,s,25,ink,'start',700);
let s=head(16,31,'Port 3 of 13')+text(980,30,'114 primes in the common strip',21,ink,'end');
const pos=([x,y])=>[21+(x-start+5)*3.6,76-(y-seam)*3.6];
const center=pos(X)[0]+1.8;
s+=box(14,51,971,50,mist)+box(center-18,51,36,50,mint);
s+=line([14,76],[985,76],hair,1.5);
for(const [i,group] of ports.entries())for(const p of group)
  s+=dot(pos(p),i===2?3.6:1.85,i===2?green:i%2?blue:ink);
s+=path('M '+(center-18)+' 51 h 36 v 50 h -36 Z',green,1.7);
s+=line([center-18,101],[15,140],green,1.4)+line([center+18,101],[333,140],green,1.4);

// Zoom in with square pixels per lattice unit. The shared edge lies
// one unit above Y. Rows on it belong to the upper square.
const f=([x,y])=>[164+18*(x-X[0]),307-18*(y-X[1])];
const edge=f([X[0],seam])[1];
s+=box(15,140,318,edge-140,'#f2f6f8')+box(15,edge,318,445-edge,'#e7f5f1');
s+=line([15,edge],[333,edge],ink,2.2);
s+=mid(174,167,'Upper tile owns neither',19,ink,700);
s+=mid(174,434,'Lower tile owns both',19,green,700);
for(const p of both)s+=dot(f(p),18*Math.sqrt(34),'none',green,1.35);
for(const p of sites)if(p[3])s+=dot(f(p),2.7,steel);
s+=line(f(X),f(Y),green,5);
for(const p of both)s+=dot(f(p),7,green,'white',2);
s+=mid(34,324,'X',22,green,700)+path('M 47 316 H 155 L 161 310',green,1.7);
s+=mid(314,306,'Y',22,green,700)+path('M 302 298 H 191 L 185 292',green,1.7);

s+=head(371,158,'Which prime is farther from zero?');
const tx=379,cx=673,cy=884;
s+=mid(cx,200,'X',22,ink,700)+mid(cy,200,'Y',22,ink,700);
s+=line([371,211],[984,211],hair,1.4);
function row(y,title,data,win,colour,fill){
  s+=text(tx,y,title,20,ink);
  for(const [i,x] of [cx,cy].entries()){
    if(i===win)s+=box(x-100,y-25,200,34,fill);
    s+=mid(x,y,num(data[i]),19,i===win?colour:ink,i===win?700:400);
  }
}
row(246,'Norm',both.map(norm),1,green,mint);
row(297,'Low 48 bits',old.map(w=>w>>16n),0,red,peach);
s+=text(tx,335,'The carry at Y is lost. X wins.',21,red,'start',700);
s+=line([371,354],[984,354],hair,1.4);
row(391,'Omit final 01',fresh.map(w=>w>>16n),1,green,mint);
s+=text(tx,432,'Both quotients fit. Y wins.',21,green,'start',700);

s+=head(16,490,'The 64-bit word for Y')+
   text(980,489,'48 bits for the quotient, 8 for each coordinate',20,gray,'end');
for(const [a,w,fill,c,v] of [
  [16,726,mint,green,'('+num(norm(Y))+' – 1) / 4  =  '+num(fresh[1]>>16n)],
  [742,121,'#e4eef9',blue,'x = '+coords[1][0]],
  [863,121,mist,ink,'y = '+coords[1][1]]]){
  s+=box(a,508,w-2,51,fill)+mid(a+w/2,541,v,21,c,700);
}
write('carry.svg',1000,574,'Two more bits',
  'The third port is a pair of primes in the lower square. Discarding the high bits makes the farther prime look closer. The low two bits of every norm are fixed. Discarding those preserves the order.',s);
