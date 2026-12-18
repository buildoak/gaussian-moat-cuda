// §3.4.1. Two particular farms. Keep the two rectangles fixed throughout.
import assert from 'node:assert/strict';
import {ink,gray,blue,green,red,text,mid,line,dot,path,box,write} from './build.mjs';

const prime=n=>{
  if(n<2)return false;
  for(let d=2;d*d<=n;++d)if(n%d===0)return false;
  return true;
};
const dots=[];
for(let y=8656;y<=8669;y++)for(let x=8593;x<=8613;x++){
  const n=x*x+y*y;
  assert(0<x&&x<=y&&12000**2<=n&&n<=12500**2);
  if(prime(n)) dots.push([x,y]);
}
const get=(a,b)=>{
  const p=dots.find(([x,y])=>a===x&&b===y);
  assert(p,'Missing prime at '+[a,b]);
  return p;
};
const route=[[8599,8656],[8600,8657],[8603,8658],[8606,8659],[8607,8662],
  [8605,8664],[8602,8663],[8600,8663],[8599,8666],[8602,8667],[8605,8668],
  [8608,8667]].map(p=>get(...p));
const u=route[0],w=route.at(-1);
const short=route.filter((_,i)=>i<=5||i>=10);
const left=dots.filter(([x])=>x<=8606);
const right=dots.filter(([x])=>x>=8600);
const strip=left.filter(p=>right.includes(p));
assert.deepEqual([left.length,right.length,strip.length,dots.length],[18,15,10,23]);
const cost=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
const lengths=walk=>walk.slice(1).map((q,i)=>cost(walk[i],q));
assert.deepEqual(lengths(route),[2,10,10,10,8,10,4,10,10,10,10]);
assert.deepEqual(lengths(short),[2,10,10,10,8,16,10]);
function distances(vertices,start,K){
  assert(vertices.includes(start));
  const d=new Map([[start,0]]);
  for(const [p,i] of d)for(const q of vertices)
    if(!d.has(q)&&cost(p,q)<=K)d.set(q,i+1);
  return d;
}
const once=K=>{
  const a=distances(left,u,K),b=distances(right,w,K);
  return Math.min(...strip.map(p=>(a.get(p)??Infinity)+(b.get(p)??Infinity)));
};
assert(!distances(dots,u,9).has(w));
assert.equal(distances(dots,u,10).get(w),11);
assert.equal(once(15),Infinity);
assert.equal(once(16),7);
assert.equal(distances(dots,u,16).get(w),7);
assert(short.slice(1).every(p=>right.includes(p))&&left.includes(short[1]));
for(const p of dots)for(const q of dots)if(cost(p,q)<=10)
  assert([left,right].some(v=>v.includes(p)&&v.includes(q)));
const changes=[1,5,10];
function components(vertices){
  // Vertices are in increasing (y,x) order, i.e. face order on this strip.
  const result=[];
  for(const p of vertices)if(result.every(s=>!s.has(p)))result.push(distances(vertices,p,10));
  return result;
}
const ports=components(strip);
assert.deepEqual(ports.map(p=>p.size),[3,3,4]);
changes.forEach((i,j)=>assert(ports[j].has(route[i])));
const [A,C]=components(left).filter(s=>strip.some(p=>s.has(p)));
const [B,D]=components(right).filter(s=>strip.some(p=>s.has(p)));
assert(A.has(u)&&D.has(w));
assert.deepEqual([A,B,C,D].map(s=>s.size),[4,10,12,5]);
for(const [i,p] of ports.entries()){
  for(const v of p.keys()){
    assert.deepEqual([A,B,C,D].map(s=>s.has(v)),[i===0,i<2,i>0,i===2]);
  }
}
assert(!strip.some(v=>A.has(v)&&D.has(v)));
const groups=[A,B,C,D];
for(let i=1;i<route.length;i++){
  const g=groups[changes.filter(j=>j<i).length];
  assert(g.has(route[i-1])&&g.has(route[i]));
}

let s='';
const xy=([x,y])=>[74+24*(x-8593),366-24*(y-8656)];
const light='#CEDDE3',pale='#E9F1FA',mint='#E2F4EF',sun='#FFE8B3',ochre='#673606';
for(const [i,c,f,label] of [[0,pale,blue,'Left only'],[1,'#FFF7E6',ochre,'In both'],[2,mint,green,'Right only']]){
  const l=62+i*168;
  s+=box(l,42,168,336,c)+mid(l+84,27,label,22,f,700);
}
for(let x=8593;x<=8613;x++)for(let y=8656;y<=8669;y++)s+=dot(xy([x,y]),1.35,'#B7C9CD');
for(const x of [8600,8606]){
  const xedge=xy([x,0])[0]+(x===8600?-12:12);
  s+=line([xedge,42],[xedge,378],'#B08E57',1.5,'4 5');
}
for(const x of [8593,8600,8606,8613])s+=mid(xy([x,0])[0],404,x,19,gray);
for(const y of [8656,8660,8664,8669])s+=text(54,xy([0,y])[1]+7,y,19,gray,'end');
function arrow(a,b,c,t=.53,sz=9){
  const d=Math.hypot(b[0]-a[0],b[1]-a[1]);
  const x=(b[0]-a[0])/d*sz,y=(b[1]-a[1])/d*sz;
  const h=a[0]+(b[0]-a[0])*t,k=a[1]+(b[1]-a[1])*t;
  s+=path('M '+[h+x*.6,k+y*.6]+' L '+[h-.62*x-.61*y,k-.62*y+.61*x]+
    ' L '+[h-.62*x+.61*y,k-.62*y-.61*x]+'Z',c,1,'',c);
}
s+=line(xy(route[5]),xy(route[10]),red,3.5,'5 7');
s+=text(373,134,'4',23,red,'start',700);
for(let i=1;i<route.length;++i){
  const c=changes.filter(j=>j<i).length%2===0?blue:green;
  const a=xy(route[i-1]),b=xy(route[i]);
  s+=line(a,b,c,4.8);
  if(cost(route[i-1],route[i])>=8)arrow(a,b,c,.5,11);
}
function badge(pt,num){
  const [x,y]=pt;
  return dot(pt,15,sun,ochre,2.1)+mid(x,y+7,num,21,ochre,700);
}
for(const p of dots){
  const i=changes.indexOf(route.indexOf(p));
  const end=p===u||p===w;
  s+=i>=0?badge(xy(p),i+1):dot(xy(p),end?8.8:6.6,ink,'white',1.7);
}
s+=text(199,364,'u',24,blue,'end',700)+text(452,104,'w',24,green,'start',700);
s+=line([597,9],[597,407],light,1.6);

s+=mid(788,27,'Where can we meet?',23,ink,700);
s+=mid(818,66,'Right farm',20,green,700);
s+=line([708,79],[928,79],green,1.8);
s+=mid(763,106,'B',22,green,700)+mid(873,106,'D   (w)',22,green,700);
s+=mid(658,106,'Left',20,blue,700);
for(let i=0;i<2;i++){
  s+=mid(658,163+78*i,i?'C':'A   (u)',22,blue,700);
  for(let j=0;j<2;j++){
    const x=708+j*110,y=117+i*78;
    s+=box(x,y,110,78,i||!j?'#F4F7F8':'#FCEFE8')+path('M '+[x,y]+'h110v78h-110Z','#BBCDD5',1.6);
  }
}
const pts=[[763,156],[763,234],[873,234]];
for(let i=0;i<2;i++){
  const c=i?blue:green;
  s+=line(pts[i],pts[i+1],c,3.7);
  arrow(pts[i],pts[i+1],c,.5,11);
}
pts.forEach((p,i)=>s+=badge(p,i+1));
s+=mid(873,163,'None',21,red,700);
for(const [idx,label] of ['A','B','C','D'].entries()){
  const x=652+idx*92;
  const c=idx%2===0?blue:green;
  s+=mid(x,329,label,26,c,700);
  if(idx<3){
    s+=line([x+17,320],[x+74,320],gray,2.8);
    arrow([x+17,320],[x+74,320],gray,.89,8);
    s+=badge([x+42,320],idx+1);
  }
}
s+=mid(790,370,'Three changes, eleven jumps.',21,ink,650);
s+=mid(790,400,'One change needs a jump of 4.',20,red,650);
write('handover.svg',968,417,'Please pass the pencil back',
  'All 23 Gaussian primes in two surveys. To get from u to w in jumps of at most the square root of ten, '+
  'follow the coloured path from the bottom upwards. The pencil changes hands in ports 1, 2 and 3. '+
  'The left farmer connects ports 2 and 3 through group C. The right farmer connects 1 and 2 through B. '+
  'No shared prime joins the starting group A directly to the finishing group D. The broken line would need a jump of four.',s);
console.log('23 primes. Port sizes 3, 3, 4. Cost 10 with three handovers, 16 with one.');
