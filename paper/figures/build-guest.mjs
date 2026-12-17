// The first part is a sample at constant jump intervals. The end is at unit resolution.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {ink,green,blue,red,gray,text,mid,path,dot,line,box,write} from './build.mjs';

const raw=gunzipSync(readFileSync(new URL('../../verification/direct-walk/guest36.json.gz',import.meta.url)));
assert.equal(createHash('sha256').update(raw).digest('hex'),'49095501626ccd60b4ed44433acffc2725bd0beb94e2ffa8067e0f242f72d6a0');
const {path:steps,k_sq:k,r_inner:r,r_outer:R}=JSON.parse(raw);
const walk=steps.map(({a,b})=>[a,b]);
const norm=([x,y])=>x*x+y*y;
const tip=norm([33129139,58086090]);
const [x0,y0]=walk.at(-1);
assert.deepEqual([k,r,R,walk.length],[36,66607390,66869534,280810]);
assert.equal(R*R-norm([x0,y0]),86247);
let last=0, inward=0, large=0;
for(const [j,p] of walk.entries()){
  const n=norm(p);
  assert(Number.isSafeInteger(n) && n>=r*r && n<=R*R);
  assert.equal(n>tip,j>=280808);
  if(n<last)inward++;
  if(j){
    const jump=norm(p.map((t,i)=>t-walk[j-1][i]));
    assert(jump>0 && jump<=36);
    if(jump===36)large++;
  }
  last=n;
}
assert.deepEqual([inward,large],[106584,32603]);
const axis='#bacbd1',wash='#e0f2eb',fmt=n=>n.toLocaleString('en-US');
const poly=ps=>'M'+ps.map(p=>p.map(n=>n.toFixed(3)).join(' ')).join(' L');
const spot=([x,y])=>[55+(y-walk[0][1])/650,187-(x-12420000)/650];
let s=mid(252,29,'280,809 jumps',24,ink,700)+mid(744,29,'The last three',24,ink,700);
s+=line([505,3],[505,433],axis,1.5);
const sampled=walk.filter((p,i)=>i%64===0||i===walk.length-1);
const first=spot(walk[0]), end=spot(walk.at(-1));
s+=path(poly(sampled.map(spot)),blue,2);
s+=dot(first,6.8,blue,'white',1.4)+dot(end,7.2,green,'white',1.4);
s+=text(55,227,'First prime',19,blue,'start',650);
s+=text(454,77,'Last prime',19,green,'end',650);
s+=line([242,235],[242+100000/650,235],gray,2.2);
for(const x of [242,242+100000/650])s+=line([x,230],[x,240],gray,2.2);
s+=mid(319,220,'100,000 units',17,gray);
s+=line([19,263],[480,263],axis,1.4);
for(const [i,[value,unit]] of [
  ['106,584','jumps towards zero'],
  ['32,603','jumps of length six'],
  ['2','primes past the record']
].entries()){
  const y=307+46*i,c=i===2?red:ink;
  s+=text(159,y,value,24,c,'end',700)+text(180,y,unit,22,c,'start',i===2?650:400);
}

// The large circles are nearly straight in this window. Sample each integer column.
const h=22, center=[693,103];
const xy=(u,v)=>[center[0]+u*h,center[1]-v*h];
const level=(s,u)=>Math.sqrt(s-(x0+u)**2)-y0;
const col=Array.from({length:19},(_,i)=>i-6);
const rim=n=>col.map(u=>xy(u,level(n,u)));
const upper=rim(R*R), lower=rim((R-6)**2), record=rim(tip);
s+=path(poly([...upper,...lower.slice().reverse()])+' Z','none',0,'',wash);
for(let y=-13;y<=1;y++)for(const x of col)s+=dot(xy(x,y),1.32,axis);
s+=path(poly(upper),green,2.1)+path(poly(lower),green,1.9,'6 5');
s+=path(poly(record),red,2.2);
const cropped=walk.slice(-4).map(([x,y])=>xy(x-x0,y-y0));
s+=path(poly(cropped),blue,3.9);
for(const [i,p] of cropped.entries())s+=dot(p,7.4,i>=2?green:blue,'white',1.6);
const [A,B,C,D]=cropped;
s+=text(A[0]-14,A[1]+5,'A   280,806',18,blue,'end',600);
s+=text(B[0]-8,B[1]+30,'B   280,807',18,blue,'end',600);
s+=text(C[0]+17,C[1]+4,'C   280,808',18,green,'start',650);
s+=text(D[0]-15,D[1]-37,'D   280,809',18,green,'end',650);
s+=line([D[0]-11,D[1]-31],[D[0]-3,D[1]-12],green,1.5);
s+=text(951,113,'Outer circle',18,green,'end',650);
s+=text(951,252,'Six units in',18,green,'end',650);
s+=text(787,326,'Reach from zero',18,red,'start',650);
s+=line([883,305],xy(10.5,level(tip,10.5)),red,1.5);
s+=line([831,371],[831+3*h,371],gray,2.1);
for(const x of [831,831+3*h])s+=line([x,366],[x,376],gray,2.1);
s+=mid(864,399,'3 units',17,gray);
write('guest.svg',984,434,'The two primes farther out than the impala from zero',
 'The path has '+fmt(steps.length)+' primes. Every 64th position and the end appear on the left, with the second coordinate running to the right and the first upwards. The right panel uses ordinary coordinates and shows every jump from number 280,806 onwards. The penultimate landing and the finish are both in the outer collar, beyond the circle of radius '+Math.sqrt(tip).toFixed(3)+'.',s);
