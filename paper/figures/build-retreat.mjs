// Distances are measured from the actual origin, even in the local drawing.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,red,gray,text,mid,box,path,dot,line,write} from './build.mjs';

const data=JSON.parse(readFileSync(new URL('../../verification/source32/turn/retreat.json', import.meta.url)));
const {base,entries,chain,witness:v,with_repeats:w,rows}=data;
const distance=(p,q)=> (p[0]-q[0])**2+(p[1]-q[1])**2;
const n=([x,y])=>distance([x+base[0],y+base[1]],[0,0]);
assert.deepEqual(base,[3587889,24023000]);
assert.deepEqual(v.slice(15,20),chain);
const approved=new Set(rows.map(r=>[r.x,r.y].join()));
function audit(a,steps,total,longest) {
  assert.equal(a.length,1+steps);
  assert.deepEqual(a[0],[-48,-54]);
  assert.deepEqual(a.at(-1),[0,0]);
  let count=0,run=0,max=0;
  for (const [i,p] of a.entries()) {
    assert(approved.has(p.join()));
    assert(Number.isSafeInteger(n(p)));
    if(!i)continue;
    const len=distance(p,a[i-1]);
    assert(0<len&&len<=34);
    if(n(p)<n(a[i-1])) {count++;run++;max=Math.max(run,max);}
    else run=0;
  }
  assert.deepEqual([count,max],[total,longest]);
}
audit(v,43,11,5);
audit(w,65,22,2);
const xy=([x,y])=>[151+(x+34)*17,148-(y+38)*17];
const radius=p=>Math.sqrt(n(p));
const delta=p=>(n(p)-n(v[0]))/(radius(p)+radius(v[0]));
const grayLine='#D6E0E2';
const num=x=>String(x).replace('-','−');
const label=p=>'('+p.map(num).join(', ')+')';
let s=mid(185,31,'Four ways in',24,ink,700)+mid(686,31,'One of the 135 shortest walks with eleven inward jumps',21,ink,700);
s+=line([367,9],[367,452],grayLine);
for(const a of entries){
  assert(distance(a,chain[0])<=34 && n(a)>n(chain[0]));
  // Separate the two vertical jumps into the gate. One skips a prime.
  const p=xy(a), c=distance(a,v[14])===0 ? red : gray;
  s+=(a[0]===-34&&a[1]===-34 ? path('M151 80 Q181 114 151 148',c,3)
                               : line(p,xy(chain[0]),c,3));
}
for(const p of entries) s+=dot(xy(p),6,ink);
s+=path('M'+chain.map(xy).join(' L'),red,4);
for(const [i,p] of chain.entries()){
  const [x,y]=xy(p);
  s+=dot([x,y],7,red,'white',1.7);
  const anchor=i>=2?'end':'start';
  s+=text(x+(anchor==='start'?18:-18),y+7,label(p),20,ink,anchor);
}
s+=mid(184,399,'One way through.',21,ink,700)+mid(184,435,'Five jumps towards zero.',21,red,700);
const X=i=>458+i*11.95,Y=d=>325-3.93*d;
s+=box(X(14),56,X(19)-X(14),301,'#FCF0E7');
for(const d of [0,20,40,60]){
  s+=line([X(0),Y(d)],[X(43),Y(d)],d===0?gray:grayLine,d===0?2:1.5);
  s+=text(444,Y(d)+7,d?'+'+d:'0',19,gray,'end');
}
for (const [i,p] of v.entries()) {
  const q=[X(i),Y(delta(p))];
  if(i){
    const down=n(p)<n(v[i-1]), c=down?red:green;
    s+=line([X(i-1),Y(delta(v[i-1]))],q,c,down?4.6:3);
    if(down)s+=line([X(i),369],[X(i),385],red,6);
  }
  s+=dot(q,i===0||i===43?6:3.25,ink);
}
s+=mid(X(0),307,'Z',21,ink,700)+mid(X(43),72,'E',21,ink,700);
s+=mid(X(16.5),89,'15–19',19,red,700);
s+=mid(X(16.5),116,'↓',23,red,700);
for(const i of [0,10,20,30,43])s+=mid(X(i),415,i,19,gray);
s+=mid(703,450,'Jump number',21,ink,700);
write('retreat.svg',1000,466,'Five jumps towards the origin',
 'Offsets at the left are relative to the last prime E. The graph gives distance from zero minus the starting radius at Z. The eleven bars mark inward jumps, five of them consecutive.',s);
