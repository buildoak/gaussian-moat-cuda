// Both drawings in the same coordinates as Figure 28.
import {ink,blue,red,green,mid,text,line,dot,box,path,write} from './build.mjs';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {prime} from '../evidence/runner/data.mjs';

const raw=f=>readFileSync(new URL('../../formal/island/tickets/'+f,import.meta.url),'utf8');
const [P,Q,T,R,S]=[[78919,66888840],[78925,66888842],[78928,66888837],
                   [78934,66888835],[78934,66888839]];
const gap=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
const norm=p=>gap(p,[0,0]);
const discs=[Q,T];
const entrances=[P,R,S].flatMap(p=>discs.filter(q=>gap(p,q)<=40).map(q=>[p,q]));
assert.deepEqual(entrances,[[P,Q],[R,T],[S,T]]);
assert(entrances.every(([a,b])=>gap(a,b)===40));
assert.equal(gap(Q,T),34);
assert.equal(gap(R,S),16);

const table=JSON.parse(raw('Pair.lean').match(/def table : List Nat :=\s*(\[[\s\S]*?\])/)[1]);
assert.equal(table.length,288);
const near=p=>Math.min(...discs.map(q=>gap(p,q)))<=40;
const points=table.map((d,i)=>[78919+i%16,66888831+Math.floor(i/16)]);
const composite=[],primes=new Map();
for(const [i,p] of points.entries()){
  const d=table[i],n=norm(p);
  assert(Number.isSafeInteger(n));
  assert.equal(near(p),d!==0);
  if(d===0)continue;
  if(d!==1){
    assert(d>1&&d<n&&BigInt(n)%BigInt(d)===0n);
    composite.push(p);
  } else {
    assert([P,Q,T,R,S].some(q=>gap(p,q)===0));
    primes.set(n,p);
  }
}
assert.equal(composite.length,195);
assert.equal(primes.size,5);
// Enumerate both disks starting from their centres, independent of the table dimensions.
const covered=new Set();
for(const [x,y] of discs)for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++){
  if(i*i+j*j<=40)covered.add(String([x+i,y+j]));
}
assert.deepEqual(covered,new Set(points.filter(near).map(String)));

const rows=raw('near.csv').trim().split('\n').slice(1).map(s=>s.split(','));
const leg=label=>rows.filter(r=>r[0]===label).map(([,x,y])=>[+x,+y]);
const road=leg('out'), ray=leg('back');
assert.equal(road.length,14);
assert.equal(gap(road.at(-1),ray[0]),40);
assert.deepEqual(road[0],P);
for(const [tag,target] of [['R',R],['S',S]]){
  const tail=ray.concat(leg(tag));
  assert.equal(tail.length,16);
  assert.deepEqual(tail.at(-1),target);
  const route=[...road,...tail,T,Q];
  const lengths=route.slice(1).map((q,i)=>gap(q,route[i]));
  assert(lengths.every((n,i)=>i===13||i===29?n===40:n>0&&n<=36));
  for(const p of route)primes.set(norm(p),p);
  assert.equal(new Set(route.map(String)).size,32);
}
for(const [n,p] of primes)assert(Number.isSafeInteger(n)&&n>37&&prime(p),'composite at '+p);
const left=([x,y])=>[53+20*(x-78919),407-20*(y-66888831)];
const right=([x,y])=>[505+8*(x-78903),66+8*(66888878-y)];
function arrow(a,b,c,w=4){
  const [x,y]=a,dx=b[0]-x,dy=b[1]-y,len=Math.hypot(dx,dy);
  const pos=(t,h)=>[x+(t*dx-h*dy)/len,y+(t*dy+h*dx)/len];
  const t=len-9;
  return line(a,pos(t-8,0),c,w)+path('M'+pos(t,0)+'L'+pos(t-12,-5.5)+'L'+pos(t-12,5.5)+'Z',c,1,'',c);
}
const label=(where,p,value,dx,dy,c)=>mid(where(p)[0]+dx,where(p)[1]+dy,value,24,c,700);
let s=mid(203,30,'Three ways in',28,ink,700)+mid(716,30,'Taking the long way round',28,ink,700);
s+=line([423,12],[423,463],'#d9e2e5',1.6);
for(const z of points.filter(near)){
  const [x,y]=left(z);
  s+=box(x-10.1,y-10.1,20.2,20.2,'#eaf1f4');
}
for(const z of composite)s+=dot(left(z),2.25,'#819aa7');
for(const [a,b] of entrances)s+=arrow(left(a),left(b),red);
s+=line(left(Q),left(T),green,4)+line(left(R),left(S),blue,4);
for(const [p,name,dx,dy,c] of [[P,'P',-23,8,blue],[S,'S',22,8,blue],
     [R,'R',22,8,blue],[Q,'Q',0,-17,green],[T,'Q′',-16,32,green]]){
  s+=dot(left(p),9,c,'white',2)+label(left,p,name,dx,dy,c);
}
s+=mid(205,464,'Every red jump costs one ticket.',22,red,650);
const tail=[...ray,...leg('S')];
for(const leg of [road,tail]){
  s+=path('M'+leg.map(right).join('L'),blue,3.6);
  for(const p of leg)s+=dot(right(p),5.4,blue,'white',1.15);
}
s+=arrow(right(road.at(-1)),right(tail[0]),red,5)+arrow(right(S),right(T),red,5);
s+=arrow(right(T),right(Q),green,3.5);
for(const [p,name,dx,dy,c] of [[P,'P',0,32,blue],[S,'S',25,9,blue],
     [Q,'Q',-1,-17,green],[T,'Q′',-12,34,green]]){
  s+=dot(right(p),8.5,c,'white',2)+label(right,p,name,dx,dy,c);
}
s+=mid(574,198,'13 jumps',22,blue,650)+mid(821,200,'15 jumps',22,blue,650);
s+=text(693,83,'1',24,red,'start',700);
s+=text(720,374,'2',24,red,'start',700);
s+=mid(715,464,'Two tickets. One last short jump.',22,green,650);
write('tickets.svg',985,482,'Three ways in and one ticket',
  'Left, all 200 possible sites within reach of Q or Q prime. Three arrows enter the pair. From P one ticket permits only the direct jump to Q. Right, a wider view. Thirteen ordinary jumps from P, one paid jump, fifteen ordinary jumps to S, one paid jump to Q prime and an ordinary jump to Q.',s);
