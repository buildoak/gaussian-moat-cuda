// Five checked states of a radial scan. Synthetic geometry, not Gaussian primes.
// Original artwork; the mechanism follows Tsuchimura, Figures 3–4.
import assert from 'node:assert/strict';

const d=45, radii=[190,210,218,245,280];
const polar=(r,a)=>[r*Math.sin(a*Math.PI/180),r*Math.cos(a*Math.PI/180)];
const points={u:polar(155,5),v:polar(155,15),w:polar(155,25),P:polar(170,5),
  B:polar(185,5),A:polar(190,25),C:polar(210,43),N:polar(218,33),
  Q:polar(245,3),T:polar(280,3)};
const names=Object.keys(points),norm=n=>Math.hypot(...points[n]);
const dist=(a,b)=>Math.hypot(points[a][0]-points[b][0],points[a][1]-points[b][1]);
const seen=(n,r)=>norm(n)<=r+1e-8;
const live=(n,r)=>seen(n,r)&&norm(n)>=r-d-1e-8;
const components=(vs)=>{const out=new Map();for(const n of vs){if(out.has(n))continue;
  const q=[n];out.set(n,n);for(const a of q)for(const b of vs)
    if(!out.has(b)&&dist(a,b)<=d+1e-8){out.set(b,n);q.push(b);}}
  return out;};
// Build the actual outward-pointer forest, independently of the BFS oracle.
const parent={},snapshots=[];
const root=(n,table)=>{let t=n,steps=0;while(table[t]!==null){
  assert(t in table);t=table[t];assert(++steps<=names.length);}return t;};
let inserted=0;
for(const r of radii){
  while(inserted<names.length&&seen(names[inserted],r)){
    const n=names[inserted],earlier=names.slice(0,inserted);
    parent[n]=null;
    const roots=new Set(earlier.filter(a=>dist(a,n)<=d+1e-8).map(a=>root(a,parent)));
    for(const a of roots)parent[a]=n;
    inserted++;
  }
  const table=Object.fromEntries(names.filter(n=>live(n,r)).map(n=>[n,parent[n]]));
  const oracle=components(names.filter(n=>seen(n,r)));
  for(const [n,p] of Object.entries(table)){
    if(p!==null){assert(p in table);assert(norm(p)>=norm(n)-1e-8);}
    for(const m of Object.keys(table))assert.equal(root(n,table)===root(m,table),oracle.get(n)===oracle.get(m));
  }
  snapshots.push({r,table,trackedRoot:root('A',parent),oracle});
}
for(const [x,y]of Object.values(points))assert(x>=0&&x<=y);
assert.deepEqual(names.filter(a=>a!=='N'&&seen(a,218)&&dist(a,'N')<=d),['A','C']);
assert.notEqual(snapshots[1].oracle.get('A'),snapshots[1].oracle.get('C'));
assert.equal(snapshots[2].oracle.get('A'),snapshots[2].oracle.get('C'));
assert.equal(snapshots[2].table.B,'A');
assert.equal(snapshots[2].table.A,'N');
assert(!('A' in snapshots[3].table)&&'N' in snapshots[3].table);
assert(norm('N')<280-d);
assert.deepEqual(Object.keys(snapshots[4].table),['Q','T']);
assert.notEqual(snapshots[4].oracle.get('A'),snapshots[4].oracle.get('T'));
// No later point in this complete schematic scan reconnects the tracked group.
assert(radii.slice(0,4).every((r,i)=>live(snapshots[i].trackedRoot,r)));
assert(!live(snapshots[4].trackedRoot,280));

import {ink,gray,green,blue,red,text,mid,path,line,box,dot,write} from './build.mjs';

// Identical scale and origin in every frame. Draw a connected witness for the
// geometric jumps. The separate lines of type record the pointer forest.
const edges=[['P','u'],['u','v'],['v','w'],['w','A'],['P','B'],['A','N'],['C','N'],['Q','T']];
assert(edges.every(([a,b])=>dist(a,b)<=d));
const shown=['B','A','C','N','Q','T'];
const offsets={B:[17,-13],A:[-24,-7],C:[24,16],N:[-2,-18],Q:[22,6],T:[20,16]};
const headings=['Track A and B','C starts alone','N joins A and C','B and A retire','The group stops'];
const notes=['A is the farthest point.','B still points to A.','N becomes the new root.','Q starts a separate group.','N falls behind the band.'];
function symbol(p,tracked,live,large=true){
  if(!live)return dot(p,large?5.5:4,'#A3B2BB');
  if(tracked)return dot(p,large?7:4.5,green,'white',1.4);
  return box(p[0]-6,p[1]-6,12,12,blue);
}
function stage(i){
  const {r,table,oracle}=snapshots[i];
  const origin=[52,343];
  const xy=([a,b])=>[origin[0]+a,origin[1]-b];
  const at=(rho,a)=>xy(polar(rho,a)),pos=n=>xy(points[n]);
  let s=text(13,26,(i+1)+'. '+headings[i],22,ink,'start',700);
  s+=path(`M ${origin} L ${at(298,0)} A 298 298 0 0 1 ${at(298,45)} Z`,'#BCCAD1',1.4,'','#F7F9FA');
  s+=path(`M ${at(r,0)} A ${r} ${r} 0 0 1 ${at(r,45)} L ${at(r-d,45)} A ${r-d} ${r-d} 0 0 0 ${at(r-d,0)} Z`,'#82ADA8',1.6,'','#D3EBE4');
  s+=path(`M44 ${343-r} h-11 v${d} h11`,ink,1.7)+mid(18,343-r+d/2+6,'d',20);
  s+=dot(origin,4,ink)+text(66,350,'0',18);
  s+=text(170,303,'r = '+r,21,ink,'start',700);
  if(i===2){
    const [x,y]=pos('N');
    s+=`<circle cx="${x}" cy="${y}" r="${d}" fill="none" stroke="${green}" stroke-width="2" stroke-dasharray="6 4"/>`;
  }
  if(i===4){
    s+=line(pos('N'),at(r,33),red,2.4,'5 4');
    s+=text(217,83,'62 > d',19,red,'start',700);
    assert.equal(r-norm('N'),62);
  }
  for(const [a,b] of edges){
    if(!seen(a,r)||!seen(b,r))continue;
    const stored=live(a,r)&&live(b,r);
    s+=line(pos(a),pos(b),stored?(a==='Q'?blue:green):'#A3B2BB',stored?3:2,stored?'':'4 4');
  }
  for(const n of names.filter(n=>seen(n,r))){
    const p=pos(n),tracked=oracle.get(n)===oracle.get('A');
    s+=symbol(p,tracked,live(n,r),shown.includes(n));
    if(shown.includes(n)&&(live(n,r)||i===4&&n==='N')){
      const [dx,dy]=i===4&&n==='N'?[-20,-9]:offsets[n];
      const label=mid(p[0]+dx,p[1]+dy,n,20,live(n,r)?ink:red,700);
      s+=label.replace('<text ','<text stroke="white" stroke-width="4" ')+label;
    }
  }
  const pointers=shown.filter(n=>n in table&&table[n]).map(n=>n+' → '+table[n]);
  s+=mid(152,381,pointers.join('    ·    '),21,ink,700);
  s+=mid(152,411,notes[i],19);
  return s;
}
let body='';
for(let i=0;i<5;i++)body+=`<g transform="translate(${i%3*316} ${Math.floor(i/3)*448})">${stage(i)}</g>`;
body+=line([10,431],[930,431],'#C5D3DA',1.5);
body+=text(650,475,'Moving band',22,ink,'start',700);
body+=text(650,517,'r − d ≤ |p| ≤ r',21)+text(650,551,'Jump limit d = 45',20);
for(const [i,label] of ['Tracked group','Other group','Retired record'].entries()){
  const y=606+41*i;
  body+=symbol([660,y],i===0,i!==2)+text(682,y+7,label,20);
}
body+=line([650,753],[686,753],green,3)+text(700,760,'Permitted jump',20);
body+=text(650,807,'B → A',21,ink,'start',700)+text(650,841,'B stores a pointer to A.',20);
write('astra23-band.svg',940,875,'Five stages of a synthetic radial scan',
  'Two rows show successive radii in a 45 degree octant. The tracked group survives a merge through N. At radius 280 the band begins at 235, beyond N at 218. Q and T remain.',body);
console.log('Verified outward pointers against all five BFS partitions. Live records by radius',snapshots.map(({r,table})=>[r,table]));
