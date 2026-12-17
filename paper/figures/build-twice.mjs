// The same displacement test from three fixed points. See Eleven.lean.
import assert from 'node:assert/strict';
import {ink,green,red,gray,text,mid,dot,line,box,write} from './build.mjs';

const a=[410,813],b=[409,814],c=[412,823],bad=[410,819],good=[413,818];
const n=([x,y])=>x*x+y*y;
const d=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
function first(t){
  for(let k=2;k*k<=t;++k)if(t%k===0)return k;
  return 0;
}
const fixed=[a,b,c];
assert(fixed.every(p=>!first(n(p))));
const candidates=[];
for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++){
  const z=[a[0]+i,a[1]+j];
  if(fixed.every(p=>d(p,z)<=36))candidates.push(z);
}
assert.deepEqual(candidates.map(p=>first(n(p))),[5,2,397,5,17,2,0]);
assert.deepEqual(candidates.filter(q=>first(n(q))===0),[good]);
assert.deepEqual(fixed.map(p=>d(p,bad)),[36,26,20]);
assert.deepEqual(fixed.map(p=>d(p,good)),[34,32,26]);
const pale='#dde5e8';
const xy=([x,y])=>[177+30*(x-410),364-30*(y-813)];
const lens=([x,y])=>[508+99*(x-409),161-74*(y-818)];
const cross=([x,y],r)=>line([x-r,y-r],[x+r,y+r],red,3)+line([x-r,y+r],[x+r,y-r],red,3);

let s=mid(208,27,'One stop in the middle',24,ink,700);
for(let i=408;i<=414;i++)s+=line(xy([i,813]),xy([i,823]),pale,1.3);
for(let j=813;j<=823;j++)s+=line(xy([408,j]),xy([414,j]),pale,1.3);
for(const p of fixed){
  s+=line(xy(p),xy(bad),red,2.6,'6 6')+line(xy(p),xy(good),green,3.3);
}
for(const p of fixed)s+=dot(xy(p),7,ink,'white',2);
for(const p of candidates){
  if(!first(n(p)))s+=dot(xy(p),9,green,'white',2);
  else if(n(p)===n(bad))s+=dot(xy(p),11,'white',red,2.5)+cross(xy(p),5.4);
  else s+=dot(xy(p),5.7,gray,'white',1.6);
}
s+=text(253,71,'(412, 823)',19,ink,'start',700);
s+=text(133,343,'(409, 814)',19,ink,'end',700)+text(191,371,'(410, 813)',19,ink,'start',700);
s+=text(160,179,'(410, 819)',19,red,'end',700)+text(284,221,'(413, 818)',19,green,'start',700);
s+=line([421,5],[421,388],'#c6d3d9',1.4);
s+=mid(703,27,'Which of these seven will do?',24,ink,700);
s+=box(458,50,496,225,'#f5f8f8');
for(let i=0;i<6;i++)s+=line([458.5+99*i,50],[458.5+99*i,275],'white',3);
for(let i=0;i<4;i++)s+=line([458,50.5+75*i],[954,50.5+75*i],'white',3);
for(const p of candidates){
  const [x,y]=lens(p),g=first(n(p));
  const col=g===397?red:g?gray:green;
  s+=mid(x,y-5,p.join(', '),18,col,700);
  s+=mid(x,y+21,g?'÷ '+g:'Prime',18,col,600);
}
s+=text(461,309,'Try dividing the norm by the number shown.',20,ink);
s+=text(461,344,'410² + 819² = 397 × 2,113',21,red,'start',700);
s+=text(461,376,'413² + 818² = 839,693',21,green,'start',700);
write('twice.svg',982,395,'Two ways of making the same mistake',
      'Jump from either of the two lower primes to the upper prime with a single stop. The two searches try the red cross and both have to start again. Only one of the seven intermediate sites, at 413 and 818, is prime.',s);
