import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

// Work in offsets from E. Verify the stored divisors. The independent
// primality proofs are in verification/source32/turn and formal/TileOp.
const root = new URL('../../verification/source32/turn/', import.meta.url);
const E = [3587889,24023000];
const Z = [-48,-54];
const read = f => readFileSync(new URL(f,root),'utf8').trim().split('\n')
  .slice(1).map(r=>r.split(',').map(Number));
export const norm = ([x,y]) => (x+E[0])**2+(y+E[1])**2;
export const d2 = ([x,y],[u,v]) => (x-u)**2+(y-v)**2;
const inRing = p => norm(p) <= 24289458**2 && norm(p) >= 101**2;
const check = (x,y,n,f) => {
  assert(Number.isSafeInteger(n) && n===norm([x,y]));
  if(f) assert(f>1 && f<n && n%f===0);
  return f===0;
};

export function turn() {
  const candidates=read('pair34.csv');
  const pair=candidates.filter(r=>check(...r)).map(r=>r.slice(0,2));
  assert.deepEqual(pair,[[8,0],[9,-3]]);
  assert.equal(candidates.length,146);
  const rows=read('landings.csv');
  assert.equal(rows.length,7031);
  const table=new Map(rows.map(([x,y,n,d,w,f])=>{
    assert.equal(check(x,y,n,f),d>=0);
    return [[x,y].join(),{p:[x,y],d,w}];
  }));
  assert.equal(table.size,rows.length);
  const start=table.get('0,0'),end=table.get(Z.join());
  const moves=[];
  for(let x=-5;x<=5;x++)for(let y=-5;y<=5;y++){
    if((x||y)&&x*x+y*y<=34)moves.push([x,y]);
  }
  assert.equal(moves.length,108);
  const tested=new Set();
  for(const [u,v] of pair) for(const [x,y] of moves) tested.add([u+x,v+y].join());
  assert.deepEqual(new Set(candidates.map(([x,y])=>[x,y].join())),tested);
  const seen=new Map([[start,1]]), ball=[[start]];
  const tried=new Set();
  for(let depth=1;depth<=43;depth++){
    const frontier=[];
    for(const from of ball.at(-1)){
      for(const [x,y] of moves){
        const q=table.get([from.p[0]+x,from.p[1]+y].join());
        assert(q);
        tried.add(q);
        if(q.d<0)continue;
        if(!seen.has(q)){
          frontier.push(q);
          assert.equal(q.d,depth);
          seen.set(q,0);
        }
        if(q.d===depth)seen.set(q,seen.get(q)+seen.get(from));
      }
    }
    ball.push(frontier);
  }
  assert.equal(tried.size,table.size);
  assert.equal(seen.size,261);
  for(const [q,w] of seen){
    assert.equal(q.w,w);
    assert(inRing(q.p));
  }
  assert.equal(end.d,43);
  assert.equal(seen.get(end),720);
  const full=ball.map(level=>level.map(t=>t.p));
  const layers=[[Z]];
  for(let depth=42;depth>=0;depth--){
    layers.unshift(full[depth].filter(p=>layers[0].some(q=>d2(p,q)<=34)));
  }
  const rightmost=full.slice(35,42).map(a=>Math.max(...a.map(p=>p[0])));
  assert.deepEqual(rightmost,[-59,-61,-65,-66,-64,-59,-57]);
  assert.equal(layers.flat().length,60);
  let paths=[[[0,0]]];
  for(const next of layers.slice(1)){
    paths=paths.flatMap(path=>next.filter(q=>d2(path.at(-1),q)<=34).map(q=>[...path,q]));
  }
  assert.equal(paths.length,720);
  const width=paths.map(p=>-49-Math.min(...p.map(q=>q[0])));
  assert.equal(width.filter(x=>x===17).length,480);
  assert.equal(width.filter(x=>x===18).length,240);
  for(const [i,level] of layers.entries()){
    assert(level.every(([x,y])=>(x < -54)===(i>=35&&i<=41) && y>=-216&&y<=40&&x<=207));
  }
  const near=new Set([start]),queue=[start];
  for(const site of queue)for(const [x,y] of moves){
    const p=[site.p[0]+x,site.p[1]+y];
    if(p[0]<-54||!inRing(p))continue;
    const q=table.get(p.join());
    assert(q);
    if(q.d>=0&&!near.has(q)){near.add(q);queue.push(q);}
  }
  assert.equal(near.size,184);
  assert(!near.has(end));
  return {E,Z,pair,layers,full,rightmost};
}
