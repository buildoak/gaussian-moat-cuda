// Original vector figures for the overview. No external dependencies.
// node paper/figures/build-module3-overview.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';
const Rin=48, Rout=112, d=6, K=d*d, S=16;
const prime=n=>{if(n<2)return false;for(let t=2;t*t<=n;t++)if(n%t===0)return false;return true;};
const gp=(a,b)=>a&&b?prime(a*a+b*b):prime(a||b)&&(a||b)%4===3;
const inside=(a,b)=>0<=a&&a<=b&&a*a+b*b>=Rin*Rin&&a*a+b*b<=Rout*Rout;
const points=[], lattice=[];
for(let b=0;b<=Rout;b++)for(let a=0;a<=b;a++)if(inside(a,b)){
  lattice.push([a,b]); if(gp(a,b))points.push([a,b]);
}
const inner=([a,b])=>a*a+b*b<=(Rin+d)**2;
const outer=([a,b])=>a*a+b*b>=(Rout-d)**2;
const dist2=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
const queue=[], parent=new Map();
points.forEach((p,i)=>{if(inner(p)){parent.set(i,null);queue.push(i);}});
let end;
for(let k=0;k<queue.length;k++){
  const i=queue[k]; if(outer(points[i])){end=i;break;}
  points.forEach((q,j)=>{if(!parent.has(j)&&dist2(points[i],q)<=K){parent.set(j,i);queue.push(j);}});
}
assert.notEqual(end,undefined);
const route=[];
while(end!==null){route.push(points[end]);end=parent.get(end);}
route.reverse();
assert(inner(route[0])&&outer(route.at(-1)));
assert(route.every(p=>inside(...p)&&gp(...p)));
assert(route.slice(1).every((p,i)=>dist2(p,route[i])<=K));
assert.equal(points.length,580);
assert.equal(route.length,11);
assert.equal(points.filter(inner).length,40);
assert.equal(points.filter(outer).length,71);
assert(Rout-Rin>2*d&&Rout-Rin>S*Math.SQRT2+2*d&&d<S/2);

// Exact lattice-based active tiles, with closed proper boundaries.
const active=[];
for(let i=0;i<=Math.floor(Rout/S);i++)for(let j=0;j<=Math.floor(Rout/S);j++){
  let hit=false;
  for(let a=i*S;a<=(i+1)*S&&!hit;a++)for(let b=j*S;b<=(j+1)*S;b++)if(inside(a,b)){hit=true;break;}
  if(hit)active.push([i,j]);
}
const contains=([i,j],[a,b])=>i*S<=a&&a<=(i+1)*S&&j*S<=b&&b<=(j+1)*S;
assert(lattice.every(p=>active.some(t=>contains(t,p))));
assert(active.every(t=>lattice.some(p=>contains(t,p))));
const fromPoints=new Set();
const owners=x=>[Math.floor(x/S),...(x>0&&x%S===0?[x/S-1]:[])];
for(const [a,b] of lattice)for(const i of owners(a))for(const j of owners(b))fromPoints.add(`${i},${j}`);
assert.deepEqual(new Set(active.map(t=>t.join(','))),fromPoints);
assert(active.some(([i,j])=>i===0&&j===7)); // Closed-boundary tile touching (0,112).

// Shared visual conventions, with all coordinates in SVG units.
const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',gray='#627684',pale='#EAF0F3',rule='#C2D0D6';
let body='';
function text(x,y,value,size=20,fill=ink,anchor='start',weight=400){
  const safe=String(value).replaceAll('&','&amp;').replaceAll('<','&lt;');
  body+=`<text x="${x}" y="${y}" font-size="${size}" fill="${fill}" text-anchor="${anchor}" font-weight="${weight}">${safe}</text>\n`;
}
function title(x,y,value,anchor='middle'){text(x,y,value,22,ink,anchor,700);}
function rect(x,y,w,h,fill='none',stroke='none',sw=1,extra=''){
  body+=`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
function dot(x,y,r,fill,stroke='none',sw=1){
  body+=`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
}
function line(x,y,u,v,stroke=gray,sw=1.5,extra=''){
  body+=`<line x1="${x}" y1="${y}" x2="${u}" y2="${v}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
const dashed='stroke-dasharray="6 5"';
function save(file,height,name,description){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img">
<title>${name}</title><desc>${description}</desc>
<rect width="940" height="${height}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  fs.writeFileSync(new URL(file,import.meta.url),svg);
  body='';
}
function sector(ox,oy,scale,lo,hi,attrs=''){
  const p=(r,t)=>[ox+scale*r*Math.cos(t),oy-scale*r*Math.sin(t)];
  const a=p(hi,Math.PI/2),b=p(hi,Math.PI/4),c=p(lo,Math.PI/4),e=p(lo,Math.PI/2);
  return `<path d="M ${a} A ${hi*scale} ${hi*scale} 0 0 1 ${b} L ${c} A ${lo*scale} ${lo*scale} 0 0 0 ${e} Z" ${attrs}/>`;
}
function arc(ox,oy,scale,r,attrs=''){
  return `<path d="M ${ox} ${oy-scale*r} A ${scale*r} ${scale*r} 0 0 1 ${ox+scale*r/Math.SQRT2} ${oy-scale*r/Math.SQRT2}" fill="none" ${attrs}/>`;
}
// The same cropped octant at the same metric scale in both figures.
const ox=90,oy=526,z=4.45;
const xy=([a,b])=>[ox+z*a,oy-z*b];
function region(){
  for(const [lo,hi,color] of [[Rin,Rout,'#F2F5F6'],[Rin,Rin+d,'#BCE4D8'],[Rout-d,Rout,'#C9DDF8']]){
    body+=sector(ox,oy,z,lo,hi,`fill="${color}"`);
  }
}
function frame(){
  for(const r of [Rin,Rout]){
    body+=arc(ox,oy,z,r,`stroke="${ink}" stroke-width="1.6"`);
    const y=oy-r*z;
    line(ox-7,y,ox,y,ink);
    text(ox-47,y+7,r,20,ink,'end');
  }
  line(...xy([0,31]),...xy([0,116]),ink);
  line(...xy([29,29]),...xy([84,84]),ink);
  text(8,195,'a = 0',20);
  line(...xy([46,45]),361,341,gray,1.1);
  text(369,347,'a = b',20);
  for(const [r,c,label] of [[Rin+d/2,teal,'I'],[Rout-d/2,blue,'O']]){
    const y=oy-z*r;
    line(ox-13,y,ox-4,y,c,2);
    text(ox-18,y+7,label,21,c,'end',700);
  }
}
region();
frame();
for(const p of points)dot(...xy(p),inner(p)||outer(p)?2.5:1.95,inner(p)?teal:outer(p)?blue:gray);
for(const [color,width] of [['white',6.5],[red,3.3]]){
  body+=`<polyline points="${route.map(p=>xy(p).join(',')).join(' ')}" fill="none" stroke="${color}" stroke-width="${width}"/>`;
}
for(const p of route)dot(...xy(p),4,'white',red,2.3);
for(const [p,label,color] of [[route[0],'p',teal],[route.at(-1),'q',blue]]){
  const [x,y]=xy(p);
  dot(x,y,7,'white',color,3);
  dot(x,y,3,red);
  body+=`<text x="${x+(label==="p"?-32:13)}" y="${y+(label==="p"?34:-37)}" fill="${color}" font-size="22" stroke="white" stroke-width="4" paint-order="stroke" font-weight="700">${label}</text>`;
}
title(505,49,'Can a prime in I reach a prime in O?','start');
text(505,85,'0 ≤ a ≤ b    ·    48 ≤ |a + bi| ≤ 112    ·    K = 36');
line(505,111,922,111,rule);
for(const [i,name,color,description,n] of [
  [0,'A',ink,'All primes in the test',points.length],
  [1,'I',teal,'Inner collar, radii 48–54',points.filter(inner).length],
  [2,'O',blue,'Outer collar, radii 106–112',points.filter(outer).length]
]){
  const y=149+i*45;
  dot(513,y-7,5,color);
  text(537,y,name,22,color,'start',700);
  text(576,y,description);
  text(917,y,n,21,ink,'end',700);
}
line(505,264,922,264,rule);
line(511,299,551,299,red,3);
for(const x of [511,531,551])dot(x,299,4,'white',red,2);
text(569,306,`${route.length-1} jumps from p to q`,21,red,'start',700);
text(505,344,'Each jump is at most 6 units long.');
text(505,379,'Origin reachability remains untested.',19,gray);
save('module3-annulus-question.svg',409,'A crossing in the annular octant','All 580 Gaussian primes are plotted. A verified path of ten jumps runs between the collars of width six. The origin lies below the plotted region.');

// Figure 10. Check the selected halo against all landings from plot A.
const C=Math.floor(Math.sqrt(K)), tile=[1,4];
const inHalo=([a,b])=>S-C<=a&&a<=2*S+C&&4*S-C<=b&&b<=5*S+C;
assert.equal(C,6);
for(const p of points.filter(p=>contains(tile,p)))for(const q of points){
  if(dist2(p,q)<=K)assert(inHalo(q),'Every neighbour of a plot prime must lie in its halo');
}
for(const testK of [36,40]){
  const margin=Math.floor(Math.sqrt(testK));
  assert.equal(margin,6);
  assert((margin+1)**2>testK);
  for(let da=-margin-1;da<=margin+1;da++)for(let db=-margin-1;db<=margin+1;db++){
    if(da*da+db*db<=testK)assert(Math.abs(da)<=margin&&Math.abs(db)<=margin);
  }
}
region();
// Omit the outline touching the sector only at its topmost point.
for(const [i,j] of active)if(j*S<Rout)rect(...xy([i*S,(j+1)*S]),S*z,S*z,'none','#9AAFB9',1.15);
frame();
const [hx,hy]=xy([S-C,5*S+C]),span=(S+2*C)*z;
rect(hx,hy,span,span,'#FBE7DF',red,2,dashed+' fill-opacity=".8"');
rect(...xy([S,5*S]),S*z,S*z,'white',ink,2.5);
for(const [i,j,label] of [[1,4,'A'],[2,4,'B'],[1,5,'C']]){
  const [x,y]=xy([(i+.5)*S,(j+.5)*S]);
  text(x+(i===2?12:0),y+8-(j===5?12:0),label,23,ink,'middle',700);
}
title(505,42,'What does farmer A survey?','start');
rect(506,66,25,25,'white',ink,2.2);
text(550,86,'Plot A is a 16 × 16 square.');
rect(506,111,25,25,'#FBE7DF',red,2,dashed);
text(550,131,'Its halo includes a 6-unit margin.');
text(505,174,'A jump from A can land in B or C.',20);
text(505,203,'The margin covers every such landing.',20);
line(505,229,922,229,rule);
for(const [i,name] of ['A','B','C'].entries()){
  const x=570+143*i;
  text(x,266,'Report '+name,20,ink,'middle',700);
  line(x,280,x,306,gray,2);
  line(x-5,300,x,306,gray,2);line(x+5,300,x,306,gray,2);
}
line(505,320,922,320,ink,2);
title(713,351,'Inter-plot Reachability Service');
text(713,384,'The IRS combines independent reports.',20,gray,'middle');
save('module3-snapped-grid.svg',409,'Overlapping surveys on aligned plots','One illustrative plot and its six-unit margin form a halo. The IRS combines reports A, B and C. The inner and outer radial collars remain distinct from the tile margin.');
console.log(JSON.stringify({primes:points.length,inner:points.filter(inner).length,outer:points.filter(outer).length,route,maximumSquaredJump:Math.max(...route.slice(1).map((p,i)=>dist2(p,route[i]))),activeTiles:active.length,latticePoints:lattice.length,checks:'PASS: primality, collars, path, jump lengths, full lattice coverage, no inactive tile selected, aligned grid, construction size inequalities, tile collar coordinate bound, halo contains every neighbour of selected plot primes'},null,2));
