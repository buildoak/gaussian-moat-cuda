import assert from 'node:assert/strict';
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
console.log('PASS', {trials:500, batches:s.batches.map(b=>b.count), chunks:s.chunks.map(c=>c.count), slabs:s.slabs.map(p=>p.count)});
