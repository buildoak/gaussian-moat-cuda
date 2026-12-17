// Schematic scheduling and memory ownership, not a CUDA trace.
// The grouping arithmetic is executable; no prime geometry is asserted.
import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import {fileURLToPath} from 'node:url';

const dir=path.dirname(fileURLToPath(import.meta.url));
const fixture={kind:'schematic scheduling; no Gaussian-prime or GPU data',heights:[3,10,2,4],target:8,slabCapacity:3};

function schedule(heights,target,capacity){
  const columns=[];let cursor=0;
  heights.forEach((count,i)=>{columns.push({i,start:cursor,count});cursor+=count;});
  const batches=[];let pending=[];let count=0;
  const flush=()=>{if(pending.length)batches.push({columns:pending,start:pending[0].start,count});pending=[];count=0;};
  for(const column of columns){
    if(column.count===0){flush();batches.push({columns:[column],start:column.start,count:0});continue;}
    if(count && count+column.count>target)flush();
    pending.push(column);count+=column.count;
  }
  flush();
  const chunks=[],slabs=[];
  batches.forEach((batch,batchIndex)=>{
    for(let offset=0;offset<batch.count;offset+=target){
      const chunk={batchIndex,start:batch.start+offset,count:Math.min(target,batch.count-offset)};
      chunks.push(chunk);
      for(let sub=0;sub<chunk.count;sub+=capacity)
        slabs.push({batchIndex,start:chunk.start+sub,count:Math.min(capacity,chunk.count-sub)});
    }
  });
  return {columns,batches,chunks,slabs,total:cursor};
}

function check(s,target,capacity){
  assert.deepEqual(s.batches.flatMap(b=>b.columns.map(c=>c.i)),s.columns.map(c=>c.i));
  for(const batch of s.batches){
    assert.equal(batch.count,batch.columns.reduce((n,c)=>n+c.count,0));
    assert(batch.count<=target || batch.columns.length===1);
    if(batch.count===0)assert.equal(batch.columns.length,1);
  }
  for(const [parts,bound] of [[s.chunks,target],[s.slabs,capacity]]){
    let next=0;
    for(const p of parts){assert.equal(p.start,next);assert(p.count>0 && p.count<=bound);next+=p.count;}
    assert.equal(next,s.total);
  }
  // Disjoint completion in arbitrary arrival order must reconstruct the
  // caller's exact tile order through destination offsets, not arrival order.
  const reports=Array(s.total).fill(null);
  for(const slab of [...s.slabs].reverse())for(let k=0;k<slab.count;k++){
    const id=slab.start+k;assert.equal(reports[id],null);reports[id]=id;
  }
  assert.deepEqual(reports,Array.from({length:s.total},(_,i)=>i));
  for(const column of s.columns)
    assert.equal(reports.slice(column.start,column.start+column.count).length,column.count);
}
const s=schedule(fixture.heights,fixture.target,fixture.slabCapacity);check(s,8,3);
assert.deepEqual(s.batches.map(b=>b.count),[3,10,6]);
assert.deepEqual(s.chunks.map(c=>c.count),[3,8,2,6]);
assert.deepEqual(s.slabs.map(c=>c.count),[3,3,3,2,2,3,3]);
assert.deepEqual(s.batches.map(b=>b.columns.map(c=>c.i)),[[0],[1],[2,3]]);
let seed=350924;
const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed;};
for(let trial=0;trial<500;trial++){
  const target=1+rand()%20,capacity=1+rand()%12;
  const heights=Array.from({length:1+rand()%20},()=>rand()%31);
  check(schedule(heights,target,capacity),target,capacity);
}

const ink='#172F40', green='#08776B', blue='#285C9D', red='#BC5029', grey='#627684';
const paleGreen='#D9F0EA', paleBlue='#E1ECFB', paleGrey='#EDF2F5', rule='#CAD6DD';
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const text=(x,y,s,size=20,color=ink,anchor='start',weight=400)=>
  `<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${color}" text-anchor="${anchor}">${esc(s)}</text>\n`;
const mid=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const title=(x,y,s,color=ink)=>text(x,y,s,23,color,'start',700);
const line=(x,y,u,v,color=ink,w=2,dash='')=>
  `<path d="M${x} ${y} L${u} ${v}" stroke="${color}" stroke-width="${w}" stroke-dasharray="${dash||'none'}" fill="none"/>\n`;
const rect=(x,y,w,h,fill,stroke='none',sw=2,dash='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" stroke-dasharray="${dash||'none'}"/>\n`;

const arrow=(x,y,u)=>line(x,y,u,y)+line(u-9,y-6,u,y)+line(u-9,y+6,u,y);
function write(name,h,label,desc,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${h}" viewBox="0 0 940 ${h}" role="img" aria-labelledby="title desc">
<title id="title">${esc(label)}</title><desc id="desc">${esc(desc)}</desc>
<rect width="940" height="${h}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round" stroke-linecap="round">
${body}</g></svg>\n`;
  fs.writeFileSync(path.join(dir,name+'.svg'),svg);
}

let b=title(12,28,'CPU · Prepare')+arrow(220,21,287)+title(319,28,'GPU · Produce')+arrow(542,21,605)+title(635,28,'CPU · Compose');
for (const [x,lines] of [
  [12,['Build the grid and tables','Batch whole columns','Send ordered coordinates']],
  [319,['Reuse one slab workspace','Find primes, groups and ports','Use separate output slots']],
  [635,['Collect reports and status','Ingest columns in grid order','Update frontier and span flag']]
]){
  lines.forEach((label,i)=>b+=text(x,67+i*30,label,20));
}
b+=line(12,151,928,151,rule)+title(12,187,'19 tiles, 256 bytes per report');
b+=text(928,187,'Host target 8 tiles    ·    Device limit 3 per slab',19,ink,'end');
const origin=186,unit=39;
for (const [row,parts,label,prefix,fill,color] of [
  [0,s.columns,'Grid columns','C',paleGrey,ink],
  [1,s.batches,'Host batches','B',paleGreen,green],
  [2,s.chunks,'Chunks','',paleBlue,blue],
  [3,s.slabs,'Device slabs','',paleGrey,ink]
]){
  const y=220+row*56;
  b+=text(12,y+27,label,20);
  parts.forEach((p,i)=>{
    const x=origin+unit*p.start,w=unit*p.count;
    b+=rect(x+2,y,w-4,40,fill,color,1.6);
    b+=mid(x+w/2,y+27,(prefix?prefix+i+' · ':'')+p.count,19,color,700);
  });
}
const l=origin+unit*s.columns[1].start,r=l+unit*s.columns[1].count;
for(const x of [l,r])b+=line(x,430,x,446,red,2.5);
b+=line(l,446,r,446,red,2.5)+mid((l+r)/2,475,'C1 needs all ten reports before composition.',20,red,700);
write('module35-execution',489,'CPU and GPU ownership and a schematic schedule',
 'Nineteen tile jobs in columns of 3, 10, 2 and 4 form batches of 3, 10 and 6. Column C1 spans two chunks and four device slabs but stays in one host batch.',b);
console.log('PASS: Complete column grouping, ordered reassembly and 500 additional schedules.');
