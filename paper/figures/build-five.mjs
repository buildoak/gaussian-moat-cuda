// Four jumps. Enumerate every walk in the plane before asking for a height.
import assert from 'node:assert/strict';
import {ink, green, blue, gray, red, text, mid, dot, line, box, write} from './build.mjs';

const norm=([x,y])=>x*x+y*y;
const height=([x,y])=>x+3*y;
const move=([x,y],[u,v])=>[x+u,y+v];
const diff=([x,y],[u,v])=>[x-u,y-v];
function prime(n) {
  if(n<2)return false;
  for(let i=2;i*i<=n;i++)if(n%i===0)return false;
  return true;
}
const landing=([x,y])=>x*y!==0 ? prime(norm([x,y])) :
  Math.abs(x+y)%4===3 && prime(Math.abs(x+y));
const offsets=[];
for(let x=-6;x<=6;x++)for(let y=-6;y<=6;y++) {
  const n=norm([x,y]);
  if(n>0&&n<=36)offsets.push([x,y]);
}
const start=[1,4], goal=[5,26], roads=[];
function travel(route,k){
  const a=route.at(-1);
  if(!k){
    if(norm(diff(a,goal))===0)roads.push(route);
    return;
  }
  if(norm(diff(a,goal))>36*k*k)return;
  for(const u of offsets){
    const p=move(a,u);
    if(landing(p))travel([...route,p],k-1);
  }
}
travel([start],4);
assert.equal(roads.length,3);
const h=[13,31,49,67,83];
for(const r of roads) {
  assert(r.every(landing));
  assert.deepEqual(r.map(height),h);
}
const points=new Map(),edges=new Map();
const x=[64,244,424,604,834];
for(const route of roads)for(const [j,p] of route.entries()){
  points.set(String(p),{pt:p,at:[x[j],j===4?242:j===0||j===3?166:p[0]===1?111:221]});
  if(j)edges.set([route[j-1],p].join(','),[route[j-1],p]);
}
assert.deepEqual([points.size,edges.size],[7,8]);
const dead=offsets.filter(v=>height(v)===18).map(v=>move([4,21],v));
assert.deepEqual(dead,[[4,27],[7,26]]);
assert.deepEqual(dead.map(norm),[745,725]);
assert(dead.every(p=>height(p)===85&&!landing(p)));
const site=p=>points.get(String(p)).at;

let s='';
s+=box(0,0,982,60,'#eff6f7');
for(const [j,t] of h.entries()){
  const last=j===4;
  s+=mid(x[j],25,'Height '+t,20,last?blue:ink,700);
  s+=mid(x[j],49,'Score '+(2*t+((t+3)%10)/2),17,gray);
  if(j)s+=mid((x[j-1]+x[j])/2,36,'+'+(t-h[j-1]),17,last?blue:green,700);
}
for(const [p,q] of edges.values()){
  const last=height(q)===83;
  s+=line(site(p),site(q),last?blue:green,4);
}
for(const [i,p] of dead.entries()){
  const y=89+65*i;
  s+=line(site([4,21]),[783,y],red,2.3,'6 6');
  s+=line([776,y-7],[790,y+7],red,3)+line([776,y+7],[790,y-7],red,3);
  s+=text(805,y-2,'('+p.join(', ')+')   h = 85',19,red,'start',700);
  s+=text(805,y+21,norm(p)+' = 5 × '+norm(p)/5,17,ink);
}
s+=mid(701,103,'+18',17,red,700);
s+=mid(691,181,'+18',17,red,700);
s+=mid(705,233,'+16',17,blue,700);
for(const {pt,at} of points.values()){
  const [u,v]=at;
  const col=height(pt)===83?blue:green;
  s+=dot(at,9,col,'white',2);
  s+=mid(u,v+(v===221||v===242?33:-20),'('+pt.join(', ')+')',20,ink,700);
}
s+=line([0,294],[982,294],'#c3d2d9',1);
s+=text(9,321,'A jump of (0, 6) or (3, 5) gains 18.',19,green,'start',700);
s+=text(505,321,'The last jump is (1, 5). It gains 16.',19,blue,'start',700);
write('five.svg',982,334,'Three ways of gaining seventy in four jumps',
  'Read from left to right. Three routes from (1, 4) pass through (4, 21). The two displacements giving a fourth gain of eighteen would land on composites. All three routes instead end at (5, 26). Each jump increases the score by 35.',s);
