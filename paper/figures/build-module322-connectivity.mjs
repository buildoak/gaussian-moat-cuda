// Checked mathematical illustrations for §3.2.2; not a CUDA execution trace.
// node paper/figures/build-module322-connectivity.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';

const K=36,S=24,C=6,ta=2400,tb=1000008,rin=1000008,rout=1000200,h=S+2*C+1;
const amin=ta-C,bmin=tb-C,amax=ta+S+C,bmax=tb+S+C;
const trialPrime=n=>{if(n<2)return false;if(n%2===0)return n===2;for(let d=3;d*d<=n;d+=2)if(n%d===0)return false;return true;};
// Independent prime oracle: Eratosthenes supplies all possible prime divisors.
const limit=Math.floor(Math.sqrt(amax*amax+bmax*bmax));
const sieve=new Uint8Array(limit+1),divisors=[];
for(let p=2;p<=limit;p++)if(!sieve[p]){
  divisors.push(p);if(p*p<=limit)for(let q=p*p;q<=limit;q+=p)sieve[q]=1;
}
const sievePrime=n=>{if(n<2)return false;for(const p of divisors){if(p*p>n)break;if(n%p===0)return n===p;}return true;};
const points=[];
for(let y=0;y<h;y++)for(let x=0;x<h;x++){
  const a=amin+x,b=bmin+y,n=a*a+b*b;
  const prime=trialPrime(n);assert.equal(prime,sievePrime(n));
  if(0<=a&&a<=b&&rin*rin<=n&&n<=rout*rout&&prime)points.push({a,b,x,y,n,i:points.length});
}
assert.equal(points.length,50);
const popcount=n=>{let k=0;n>>>=0;while(n){n=(n&(n-1))>>>0;k++;}return k;};
const words=Math.ceil(h/32),bitmap=new Uint32Array(h*words),prefix=[0];
for(const p of points)bitmap[p.y*words+(p.x>>>5)]|=1<<(p.x&31);
for(let y=0;y<h;y++){
  let count=0;for(let w=0;w<words;w++)count+=popcount(bitmap[y*words+w]);
  prefix.push(prefix[y]+count);
}
const occupied=(x,y)=>0<=x&&x<h&&0<=y&&y<h&&Boolean((bitmap[y*words+(x>>>5)]>>>(x&31))&1);
const index=(x,y)=>{
  let i=prefix[y];for(let w=0;w<(x>>>5);w++)i+=popcount(bitmap[y*words+w]);
  return i+popcount(bitmap[y*words+(x>>>5)]&((x&31)===0?0:(2**(x&31)-1)));
};
for(const p of points)assert.equal(index(p.x,p.y),p.i);
for(let y=0;y<h;y++)for(let x=0;x<h;x++)assert.equal(occupied(x,y),points.some(p=>p.x===x&&p.y===y));
assert.equal(prefix.at(-1),points.length);
function stencil(k){const c=Math.floor(Math.sqrt(k)),ds=[];for(let y=-c;y<=0;y++)for(let x=-c;x<=c;x++)if((y<0||x<0)&&x*x+y*y<=k)ds.push([x,y]);return ds;}
for(const [k,n] of [[36,56],[40,64]]){
  const ds=stencil(k),set=new Set(ds.map(d=>d.join(',')));assert.equal(ds.length,n);
  for(let y=-10;y<=10;y++)for(let x=-10;x<=10;x++)if(x*x+y*y>0&&x*x+y*y<=k)assert(set.has(`${x},${y}`)!==set.has(`${-x},${-y}`));
}
const ds=stencil(K),edges=[];
for(const p of points)for(const [dx,dy] of ds){const x=p.x+dx,y=p.y+dy;if(occupied(x,y)){const j=index(x,y);assert(j<p.i);edges.push([j,p.i]);}}
const d2=(p,q)=>(p.x-q.x)**2+(p.y-q.y)**2;
const allPairs=[],adj=points.map(()=>[]);
for(let i=0;i<points.length;i++)for(let j=i+1;j<points.length;j++)if(d2(points[i],points[j])<=K){allPairs.push([i,j]);adj[i].push(j);adj[j].push(i);}
const edgeKeys=es=>es.map(e=>e.join(',')).sort();
assert.equal(new Set(edgeKeys(edges)).size,edges.length);
assert.deepEqual(edgeKeys(edges),edgeKeys(allPairs));
// Independent BFS labels, without bitmap, stencil or union–find.
const bfs=points.map(()=>-1),sizes=[];
for(let i=0;i<points.length;i++)if(bfs[i]<0){const q=[i];bfs[i]=i;for(const j of q)for(const k of adj[j])if(bfs[k]<0){bfs[k]=i;q.push(k);}sizes.push(q.length);}
assert.deepEqual(sizes,[49,1]);
const find=(parent,i)=>{while(parent[i]!==i)i=parent[i];return i;};
function uf(es){const parent=points.map(p=>p.i);for(const [i,j] of es){const a=find(parent,i),b=find(parent,j);parent[Math.max(a,b)]=Math.min(a,b);}return parent.map((_,i)=>find(parent,i));}
const roots=uf(edges);assert.deepEqual(roots,bfs);assert.deepEqual(uf([...edges].reverse()),bfs);
// Several deterministic edge schedules check representative independence.
for(let seed=1;seed<=16;seed++){
  let state=seed;const ordered=[...edges];for(let i=ordered.length-1;i>0;i--){state=(Math.imul(state,1664525)+1013904223)>>>0;const j=state%(i+1);[ordered[i],ordered[j]]=[ordered[j],ordered[i]];}assert.deepEqual(uf(ordered),bfs);
}
const p=points[44],earlier=edges.filter(e=>e[1]===p.i).map(e=>e[0]);
assert.deepEqual([p.y,p.x,prefix[p.y]],[33,34,41]);
assert.deepEqual(points.filter(q=>q.y===p.y).map(q=>[q.x,q.i]),[[2,41],[28,42],[32,43],[34,44]]);
assert.deepEqual(earlier,[35,39,42,43]);
assert.equal(popcount(bitmap[33*words]),2);assert.equal(popcount(bitmap[33*words+1]&3),1);
assert.equal(index(34,33),44);assert.equal(roots[44],0);assert.equal(roots[5],5);assert.equal(d2(points[44],points[0]),1684);
// Production-sized multiword coverage, including 31/32 and 255/256 boundaries.
const probeColumns=[0,2,31,32,63,64,95,96,127,128,159,160,191,192,223,224,255,256,268];
const probeBits=new Uint32Array(9);for(const x of probeColumns)probeBits[x>>>5]|=1<<(x&31);
for(let i=0;i<probeColumns.length;i++){
  const x=probeColumns[i];let rank=0;for(let w=0;w<(x>>>5);w++)rank+=popcount(probeBits[w]);
  rank+=popcount(probeBits[x>>>5]&((x&31)===0?0:(2**(x&31)-1)));assert.equal(rank,i);
}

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
// Figure 14. In the bitmap and the enlarged row, columns increase to the right.
title(158,27,'Occupancy bitmap');
title(630,27,'Row 33 in two 32-bit words');
const bx=43,by=63,step=7;
const bitXY=(x,y)=>[bx+x*step,by+(h-1-y)*step];
for(let y=0;y<h;y++)for(let x=0;x<h;x++){
  const [u,v]=bitXY(x,y);
  rect(u,v,6.2,6.2,occupied(x,y)?blue:pale);
}
const rowY=bitXY(0,p.y)[1];
rect(bx-2,rowY-2,h*step+3,step+3,'none',red,2);
text(32,rowY+10,p.y,19,red,'end',700);
text(32,by+h*step,0,18,gray,'end');
text(24,208,'y',19,ink,'middle',700);
for(const x of [0,18,36])text(bitXY(x,0)[0]+3,346,x,18,gray,'middle');
text(172,375,'x',19,ink,'middle',700);
text(171,414,'37 × 37 sites, 50 set bits',19,ink,'middle');
line(306,rowY+3,329,rowY+3,red,2);
line(324,rowY-2,329,rowY+3,red,2);
line(324,rowY+8,329,rowY+3,red,2);
function bit(x,u,y,w){
  const on=occupied(x,p.y),target=x===p.x;
  rect(u,y,w-1,30,target?red:on?blue:pale);
  if(target)rect(u-1,y-3,w+1,36,"none",ink,1.6);
  text(u+(w-1)/2,y+22,Number(on),19,on?'white':gray,'middle',on?700:400);
  if(x>=32||[0,2,28,31].includes(x))text(u+(w-1)/2,y+53,x,18,target?red:ink,'middle',target?700:400);
}
text(342,65,'Columns 0–31',19);
for(let x=0;x<32;x++)bit(x,342+x*18.4,76,18.4);
text(342,171,'Columns 32–36',19);
for(let x=32;x<h;x++)bit(x,342+(x-32)*40,182,40);
text(565,204,'Stop before column 34.',20,red,'start',700);
text(565,235,'The other 27 bits are padding.',19,gray);
line(342,262,928,262,rule);
for(const [x,label,n,color] of [[410,'Earlier rows',prefix[p.y],ink],[567,'Bits 0–31',2,blue],[725,'Bits 32–33',1,blue],[879,'Index',p.i,red]]){
  text(x,298,label,19,ink,'middle');
  text(x,339,n,27,color,'middle',700);
}
for(const [x,sign] of [[489,'+'],[646,'+'],[803,'=']])text(x,339,sign,26,gray,'middle');
line(342,361,928,361,rule);
text(342,404,`Record ${p.i} stores the position ${h} × ${p.y} + ${p.x} = ${h*p.y+p.x}.`,21);
save('module322-connectivity.svg',430,'Bitmap rank lookup for one Gaussian prime','The highlighted row contains four primes. The 41 primes in earlier rows, two in the previous word and one before the selected bit in this word give index 44.');

// Figure 15. The left side uses Euclidean coordinates. The right is a schematic.
title(232,27,'Earlier neighbours of prime 44');
title(706,27,'Parent pointers after compression');
const z=32,xy=(x,y)=>[56+(x-28)*z,99+(33-y)*z];
const boundary=xy(h-1,p.y)[0]+z/2;
for(let y=27;y<=33;y++)for(let x=28;x<=40;x++){
  const [u,v]=xy(x,y),probe=ds.some(([dx,dy])=>x===p.x+dx&&y===p.y+dy);
  rect(u-15,v-15,30,30,x>=h?'#D9E0E4':probe?'#E2EDF9':'#F6F8F9');
  if(probe){
    if(x<h)dot(u,v,3.1,'#809AB5');
    else {line(u-3,v-3,u+3,v+3,gray);line(u+3,v-3,u-3,v+3,gray);}
  }
}
line(boundary,78,boundary,311,gray,1.7,dashed);
text(391,66,'x > 36',19,gray,'middle');
const [cx,cy]=xy(p.x,p.y);
for(const j of earlier){
  const q=points[j];
  line(cx,cy,...xy(q.x,q.y),blue,3.3);
}
for(const j of [...earlier,p.i]){
  const q=points[j],[u,v]=xy(q.x,q.y),color=j===p.i?red:blue;
  dot(u,v,13,color,'white',1.5);
  text(u,v+6,j,18,'white','middle',700);
}
for(const x of [28,34,36,40])text(xy(x,33)[0],335,x,18,gray,'middle');
for(const y of [27,30,33])text(30,xy(28,y)[1]+6,y,18,gray,'end');
text(231,65,'x',19,ink,'middle',700);
text(20,153,'y',19,ink,'middle',700);
text(231,378,'56 offsets, 4 earlier neighbours',20,ink,'middle',700);
text(231,408,'Crosses mark offsets beyond the halo.',19,gray,'middle');
line(478,55,478,414,rule);
const rx=707,ry=122,childY=266;
text(rx,73,'Root of the 49-prime group',20,ink,'middle');
for(const [i,j] of [...earlier,p.i].entries()){
  const x=537+i*85,dx=rx-x,dy=ry-childY,n=Math.hypot(dx,dy);
  const u=dx/n,v=dy/n,ax=rx-u*31,ay=ry-v*31;
  assert.equal(roots[j],0);
  line(x+u*26,childY+v*26,ax,ay,gray,2,dashed);
  for(const sign of [-1,1])line(ax,ay,ax-u*7+sign*v*3,ay-v*7-sign*u*3,gray,2);
  const c=j===p.i?red:blue;
  dot(x,childY,23,'white',c,2.5);
  text(x,childY+7,j,21,c,'middle',700);
}
dot(rx,ry,26,blue);
text(rx,ry+8,'0',23,'white','middle',700);
text(rx,325,'Selected records in the same group',19,gray,'middle');
line(514,348,901,348,rule);
dot(538,390,23,'white',ink,2.5);
text(538,397,'5',21,ink,'middle',700);
text(578,397,'Prime 5 is its own root.',20);
save('module322-groups.svg',430,'Backward neighbours and final component records','Prime 44 has four earlier neighbours. After all halo edges are processed, their records point to root 0. The squared distance from prime 44 to prime 0 is 1684, exceeding the jump bound 36. Prime 5 is isolated.');
const report={scope:'mathematical illustration checks; no CUDA run or campaign certification',fixture:{K,S,C,ta,tb,rin,rout,h},counts:{latticeSites:h*h,primes:points.length,edges:edges.length,groups:sizes,backwardOffsets:ds.length},lookup:{row:p.y,col:p.x,prefix:prefix[p.y],precedingWords:2,precedingBits:1,index:p.i,packed:h*p.y+p.x},earlierNeighbours:earlier,compressedRoot:roots[44],pointerSquaredDistance:d2(points[44],points[0]),checks:['1369 norms: trial division agrees with independently sieved prime divisors','1369 bitmap membership checks against coordinate list','50 compact indices agree with row-major order','K36/K40: exactly one orientation of every permitted offset','all-pairs geometric edge set equals stencil/bitmap edge set, without duplicates','BFS partition equals union–find: 49+1 primes','18 sequential edge schedules give identical smallest-root labels','19 multiword rank boundary probes through column 268','selected neighbour and non-jump parent claims checked'],points,roots};
console.log(JSON.stringify({...report,points:undefined,roots:undefined},null,2));
