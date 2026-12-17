// Two views of John Tinsman's walk. Derived from doi:10.5281/zenodo.24600452
// (CC BY 4.0) using verification/compare-paths/draw40.py.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {ink,green,blue,red,gray,text,mid,path,dot,line,box,write} from './build.mjs';

const read=name=>readFileSync(new URL('../../verification/compare-paths/'+name,import.meta.url),'utf8');
const file=read('views.csv');
assert.equal(createHash('sha256').update(file).digest('hex'),'cf561fa4f7f4e768c59585ddf48e73262e1c69b791a779569b38e410a8272fc5');
const data=file.trim().split('\n').slice(1).map(s=>s.split(',').map(Number));
const {paths,doi}=JSON.parse(read('receipts.json'));
const walk=paths.at(-1), special=walk.pieces[47];
assert.equal(walk.k,40);
const count=walk.points-1;
let at=0,prev=[1,1],lo,hi;
for(const p of walk.pieces){
  assert.deepEqual(p.start,prev);
  const points=data.filter(d=>d[0]===p.index);
  assert.deepEqual(points[0],[p.index,at,...prev]);
  if(p.index===47){
    lo=at;
    hi=lo+p.points-1;
  }
  for(const [i,j,x,y] of points.slice(1)){
    assert.equal(j,Math.min(at+500000,points.at(-1)[1]));
    const n=BigInt(x)**2n+BigInt(y)**2n;
    assert(n>=2n && n<=(1n<<60n));
    assert(Math.hypot(x-prev[0],y-prev[1])<=(j-at)*Math.sqrt(40));
    at=j;
    prev=[x,y];
  }
  assert.equal(at,points[0][1]+p.points-1);
  assert.deepEqual(prev,p.target);
}
assert.deepEqual([at,lo,hi],[count,281880324,497236053]);
const [a,b]=[special.start,special.target],r=p=>Math.hypot(...p);
const delta=Math.round(r(b)-r(a)),chord=Math.round(Math.hypot(b[0]-a[0],b[1]-a[1]));
assert.deepEqual([delta,chord],[49978,259585054]);
assert.equal((100*(hi-lo)/count).toFixed(1),'39.1');

const XY=([i,j,x,y])=>[58+x/2e6,292-y/2e6];
const X=j=>580+390*j/count;
const Y=r=>292-223*r/850e6;
const RT=([i,j,x,y])=>[X(j),Y(Math.hypot(x,y))];
const trace=(rows,coords)=>'M'+rows.map(p=>coords(p).map(x=>x.toFixed(2)).join(' ')).join(' ');
const pale='#d8e2e7';
let s=mid(244,29,'Where did the impala go?',24,ink,700)+mid(754,29,'How far did it get?',24,ink,700);
s+=line([500,5],[500,430],pale,1.6);
const left=data.filter(p=>p[0]===47);
const [A,B]=[XY(left[0]),XY(left.at(-1))];
const [C,D]=[RT(left[0]),RT(left.at(-1))];

for(const t of [0,200,400,600,800]){
  const u=58+t*.5;
  s+=line([u,292],[u,292-Math.min(t,455)*.5],pale,1.2);
  s+=mid(u,318,t?t+'M':0,18,gray);
}
for(const t of [0,200,400]){
  const v=292-t*.5;
  s+=line([58,v],[475,v],pale,1.4);
  if(t)s+=text(51,v+6,t+'M',18,gray,'end');
}
s+=line([58,292],[285,65],pale,1.5);
s+=path('M58 292 L'+A+' A392 392 0 0 1 '+B+' Z','none',0,'','#f6f3e9');
s+=line([58,292],B,gray,1.5,'6 6');
s+=line(A,B,red,1.8,'6 5');
s+=box(X(lo),56,X(hi)-X(lo),236,'#faf0e9');
for(const t of [0,200,400,600,800]){
  const v=Y(t*1e6);
  s+=line([580,v],[970,v],pale,1.4);
  s+=text(569,v+6,t?t+'M':0,18,gray,'end');
}
for(const t of [0,100,200,300,400,500]){
  const u=X(t*1e6);
  s+=line([u,292],[u,298],gray,1.4);
  s+=mid(u,318,t?t+'M':0,18,gray);
}
for(const [pred,color,w] of [[i=>i<47,green,4.8],[i=>i>47,blue,4.8],[i=>i===47,red,5.5]]){
  const rows=data.filter(p=>pred(p[0]));
  for(const coords of [XY,RT])s+=path(trace(rows,coords),color,w);
}
for(const p of [A,B,C,D])s+=dot(p,6.7,red,'white',1.8);
for(const xy of [XY,RT]){
  s+=dot(xy(data[0]),5,green,'white',1.3);
  s+=dot(xy(data.at(-1)),6,blue,'white',1.5);
}
s+=text(403,97,'A',21,red,'end',700)+text(443,268,'B',21,red,'middle',700);
s+=text(782,64,'A',19,red,'end',700)+text(932,111,'B',19,red,'middle',700);
s+=mid(856,172,'39.1% of',19,red,650)+mid(856,198,'all jumps',19,red,650);
s+=mid(255,355,'Position in the plane',20,ink,600)+mid(772,355,'Distance from zero after this many jumps',19,ink,600);
s+=mid(247,406,'B is 259,585,054 units from A.',22,red,650);
s+=mid(755,406,'B is 49,978 units farther from zero.',22,red,650);
write('detour.svg',990,430,'One walk, two ways of measuring it',
  'Two views of the K = 40 path of John Tinsman, doi:'+doi+', CC BY 4.0. The red part is piece 047. It looks like a long arc at left and a horizontal line at right. Positions are sampled at most 500,000 jumps apart. Distances rounded to the nearest unit.',s);
