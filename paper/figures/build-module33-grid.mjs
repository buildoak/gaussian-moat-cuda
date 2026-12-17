// Exact lattice selection on an illustrative annular octant, not prime data.
import fs from 'node:fs';
import assert from 'node:assert/strict';

const S=16, Rin=48, Rout=112, K=36, C=Math.floor(Math.sqrt(K));
const inside=(a,b)=>a>=0&&b>=a&&a*a+b*b>=Rin*Rin&&a*a+b*b<=Rout*Rout;
const points=[];
for(let a=0;a<=Rout;a++)for(let b=a;b<=Rout;b++)if(inside(a,b))points.push([a,b]);
const active=[];
for(let i=0;i<=7;i++)for(let j=0;j<=7;j++){
  let hit=false;
  for(let a=i*S;a<=(i+1)*S;a++)for(let b=j*S;b<=(j+1)*S;b++)if(inside(a,b))hit=true;
  if(hit)active.push([i,j]);
}
const contains=([i,j],[a,b])=>i*S<=a&&a<=(i+1)*S&&j*S<=b&&b<=(j+1)*S;
const owners=v=>[Math.floor(v/S),...(v>0&&v%S===0?[v/S-1]:[])];
const owned=new Set();
for(const [a,b] of points)for(const i of owners(a))for(const j of owners(b))owned.add(`${i},${j}`);
assert.deepEqual(new Set(active.map(t=>t.join(','))),owned);
assert(points.every(p=>active.some(t=>contains(t,p))));
assert.equal(active.length,24);
assert.equal(points.length,4077);
// The implementation enumerates nonnegative indices for its zero-offset grid.
// Closed squares at i=-1 also touch the axis but are redundant for coverage.
const allTouching=[];
for(let i=-1;i<=7;i++)for(let j=-1;j<=7;j++)if(points.some(p=>contains([i,j],p)))allTouching.push([i,j]);
assert.equal(allTouching.length,30);
assert.deepEqual(allTouching.filter(([i])=>i<0),[[-1,2],[-1,3],[-1,4],[-1,5],[-1,6],[-1,7]]);
assert.deepEqual(points.filter(p=>contains([0,7],p)),[[0,112]]);
assert(active.some(t=>t[0]===3&&t[1]===5));
assert(!inside(64,96)); // Highlighted square protrudes beyond outer arc.
assert(2*C<S&&Rout-Rin>S*Math.SQRT2+2*Math.sqrt(K));
for(const i of new Set(active.map(t=>t[0]))){
  const rows=active.filter(t=>t[0]===i).map(t=>t[1]);
  assert.equal(Math.max(...rows)-Math.min(...rows)+1,rows.length);
}

// Reconstruct the source's endpoint-only tower algorithm independently of
// the all-points-in-all-squares fixture above. Integer roots use comparisons.
function floorRoot(n){let l=0,r=Rout;while(l<r){const m=Math.floor((l+r+1)/2);if(m*m<=n)l=m;else r=m-1;}return l;}
const ceilRoot=n=>{const f=floorRoot(n);return f*f===n?f:f+1;};
function witness(i,j){
  for(let a=i*S;a<=(i+1)*S;a++){
    if(a*a>Rout*Rout)continue;
    const lo=Math.max(j*S,a,ceilRoot(Math.max(0,Rin*Rin-a*a)));
    const hi=Math.min((j+1)*S,floorRoot(Rout*Rout-a*a));
    if(lo<=hi)return [a,lo];
  }
  return null;
}
const towers=[],enumerated=[];
for(let i=0;i<=Math.floor(Rout/S);i++){
  const L=ceilRoot(Math.max(0,Rin*Rin-((i+1)*S)**2));
  const U=floorRoot(Rout*Rout-(i*S)**2);
  let lo=Math.max(0,i-1,Math.ceil((L-S)/S)),hi=Math.floor(U/S);
  while(hi>=lo&&!witness(i,hi))hi--;
  while(lo<=hi&&!witness(i,lo))lo++;
  if(lo>hi)continue;
  const q=enumerated.length;
  for(let j=lo;j<=hi;j++)enumerated.push([i,j]);
  towers.push({i,lo,hi,q,last:enumerated.length-1});
}
assert.deepEqual(enumerated,active);
assert.deepEqual(towers.map(t=>[t.lo,t.hi,t.q]),[[2,7,0],[2,6,6],[2,6,11],[2,6,16],[3,5,21]]);
for(let i=0;i<=7;i++)for(let j=0;j<=7;j++)assert.equal(!!witness(i,j),owned.has(`${i},${j}`));
assert.deepEqual(active[19],[3,5]);
const singletons=active.flatMap((t,id)=>{const p=points.filter(p=>contains(t,p));return p.length===1?[{id,t,point:p[0]}]:[];});
assert.deepEqual(singletons.map(v=>[v.id,...v.point]),[[5,0,112],[16,48,48],[21,64,64]]);
const activeSet=new Set(active.map(t=>t.join(',')));
let diagonalPairs=0,facePairs=0;
for(const [i,j] of active){
  for(const [di,dj] of [[1,0],[0,1]])if(activeSet.has(`${i+di},${j+dj}`))facePairs++;
  for(const dj of [-1,1])if(activeSet.has(`${i+1},${j+dj}`)){
    diagonalPairs++;
    assert(activeSet.has(`${i+1},${j}`)||activeSet.has(`${i},${j+dj}`));
  }
}


const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',grey='#627684',rule='#D8E1E6';
const escapeText=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;');
const text=(x,y,s,size=20,color=ink,align='start',weight=400)=>
  `<text x="${x}" y="${y}" fill="${color}" font-size="${size}" text-anchor="${align}" font-weight="${weight}">${escapeText(s)}</text>\n`;
const head=(x,y,s)=>text(x,y,s,23,ink,'start',700);
const center=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const rect=(x,y,w,h,fill,stroke='none',sw=1,attr='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${attr}/>\n`;
const line=(x,y,u,v,color=rule,sw=1.4,attr='')=>
  `<path d="M${x},${y} L${u},${v}" fill="none" stroke="${color}" stroke-width="${sw}" ${attr}/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=1)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
function save(file,title,desc,height,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img" aria-labelledby="title desc">
<title id="title">${escapeText(title)}</title><desc id="desc">${escapeText(desc)}</desc>
<defs><pattern id="hatch" width="8" height="8" patternUnits="userSpaceOnUse"><path d="M-1 1L1 -1M0 8L8 0M7 9L9 7" stroke="#BBCAD2" stroke-width="1.3"/></pattern></defs>
${rect(0,0,940,height,'white')}<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  assert(!/NaN|undefined|Infinity/.test(svg));
  fs.writeFileSync(new URL(file+'.svg',import.meta.url),svg);
}

const ox=61,oy=525,z=3.625;
const xy=(a,b)=>[ox+a*z,oy-b*z];
const diagonal=r=>xy(r/Math.SQRT2,r/Math.SQRT2);
const sector=`M${xy(0,Rout)} A${Rout*z},${Rout*z} 0 0 1 ${diagonal(Rout)} L${diagonal(Rin)} A${Rin*z},${Rin*z} 0 0 0 ${xy(0,Rin)} Z`;
const region='#B7D6F6',excess='#FFF0D7';
let art=head(12,28,'24 closed squares')+head(470,28,'Five columns in job order');
for(let i=0;i<=6;i++)art+=line(...xy(i*S,0),...xy(i*S,128));
for(let j=0;j<=8;j++)art+=line(...xy(0,j*S),...xy(96,j*S));
for(const [i,j] of active)art+=rect(...xy(i*S,(j+1)*S),S*z,S*z,excess);
art+=`<path d="${sector}" fill="${region}"/>\n`;
for(const [i,j] of active)art+=rect(...xy(i*S,(j+1)*S),S*z,S*z,'none',grey,1.45);
art+=line(...xy(0,0),...xy(96,96),grey,1.8,'stroke-dasharray="6 5"');
art+=line(...xy(0,0),...xy(0,128),ink,1.9)+line(...xy(0,0),...xy(96,0),ink,1.9);
art+=`<path d="${sector}" fill="none" stroke="${blue}" stroke-width="3"/>\n`;
art+=rect(...xy(3*S,6*S),S*z,S*z,'none',red,4);
active.forEach(([i,j],id)=>{
  const [x,y]=xy((i+.5)*S,(j+.5)*S);
  // Give the ID a small white halo even where the arcs or bisector cross it.
  const label=center(x,y+7,id,20,id===19?red:ink,id===19?700:400);
  art+=label.replace('<text ','<text stroke="white" stroke-width="4" ')+label;
});
for(const p of singletons)art+=dot(...xy(...p.point),6,'#000000','white',1.5);
for(let a=0;a<=96;a+=16)art+=center(xy(a,0)[0],oy+27,a,18);
for(let b=16;b<=128;b+=16)art+=text(ox-13,xy(0,b)[1]+6,b,18,ink,'end');
art+=text(71,455,'45°',18);
art+=text(52,48,'b',20,ink,'start',700)+text(422,oy+6,'a',20,ink,'start',700);
art+=text(357,161,'a = b',19,grey);
art+=text(152,93,'Outer radius 112',19,blue);
art+=text(233,461,'Inner radius 48',19,blue);
art+=line(222,454,...xy(32,Math.sqrt(Rin**2-32**2)),blue,1.5);
const cols=[515,631,752,870];
['Column','Rows','First ID','Job IDs'].forEach((v,i)=>art+=center(cols[i],82,v,19,ink,700));
art+=line(470,97,926,97,grey);
for(const {i,lo,hi,q,last} of towers){
  const y=130+45*i;
  if(i===3)art+=rect(470,y-29,456,43,'#FBE8DE');
  [i,`${lo}–${hi}`,q,`${q}–${last}`].forEach((v,j)=>art+=center(cols[j],y,v,21,i===3?red:ink,i===3?700:400));
  art+=line(470,y+14,926,y+14);
}
art+=head(470,372,'Tile (3, 5)')+text(926,372,'[48, 64] × [80, 96]',20,ink,'end');
art+=text(470,413,'Job ID = 16 + (5 − 2) = 19',23,red,'start',700);
art+=line(470,439,926,439);
art+=rect(470,459,24,19,region,blue)+text(506,476,'Tested octant',19);
art+=rect(681,459,24,19,excess,grey)+text(717,476,'Excess square area',19);
art+=dot(482,509,6,'#000000')+text(506,516,'Sole tested point in a square',19);
art+=text(470,555,'S = 16     ·     4,077 lattice points     ·     Zero offset',19);
save('module33-grid','From the annular octant to 24 jobs',
  'Twenty-four fixed squares cover the annular octant where b is at least a. Jobs 5, 16 and 21 each touch it at one lattice point. Column 3 starts at row 2 with job 16, so row 5 gives job 19.',574,art);
console.log({jobs:active.length,latticePoints:points.length,towers,singletons,facePairs,diagonalPairs});
