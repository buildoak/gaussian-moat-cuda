// Candidate §2.4 illustration. Synthetic Euclidean points, NOT Gaussian primes.
// Run: node paper/figures/build-astra24.mjs
import assert from 'node:assert/strict';

const points = [
  {name:'A', x:0, y:0}, {name:'B', x:0, y:2}, {name:'C', x:2, y:1},
  {name:'D', x:6, y:1}, {name:'E', x:7, y:3}, {name:'F', x:8, y:0},
];
const K = 10;
const complete = [];
for (let a=0;a<points.length;a++) for (let b=a+1;b<points.length;b++) {
  complete.push({a,b,q:(points[a].x-points[b].x)**2+(points[a].y-points[b].y)**2});
}
complete.sort((u,v)=>u.q-v.q||u.a-v.a||u.b-v.b);

// Kruskal computes the illustration's actual Euclidean minimum spanning tree.
const parent = points.map((_,i)=>i);
const root = a => parent[a] === a ? a : (parent[a] = root(parent[a]));
const tree = [];
for (const edge of complete) {
  const a=root(edge.a), b=root(edge.b);
  if(a!==b) { parent[a]=b; tree.push(edge); }
}
assert.equal(tree.length,points.length-1);

// Independent Prim implementation, using only the coordinates, verifies weight.
const seen = new Set([0]);
let primWeight=0;
while(seen.size<points.length) {
  let best={q:Infinity};
  for(const a of seen) for(let b=0;b<points.length;b++) {
    if(seen.has(b)) continue;
    const q=(points[a].x-points[b].x)**2+(points[a].y-points[b].y)**2;
    if(q<best.q) best={a,b,q};
  }
  seen.add(best.b); primWeight+=Math.sqrt(best.q);
}
const kruskalWeight=tree.reduce((sum,e)=>sum+Math.sqrt(e.q),0);
assert.ok(Math.abs(primWeight-kruskalWeight)<1e-12);
assert.ok(Math.abs(kruskalWeight-(6+3*Math.sqrt(5)))<1e-12);

// BFS separately reconstructs components for both edge sets at every possible
// threshold transition and in every intervening interval (inclusive jump rule).
function components(edges, threshold) {
  const adj=points.map(()=>[]);
  for(const e of edges) if(e.q<=threshold) {adj[e.a].push(e.b);adj[e.b].push(e.a);}
  const visited=new Set(), groups=[];
  for(let i=0;i<points.length;i++) {
    if(visited.has(i)) continue;
    const queue=[i];visited.add(i);
    for(let j=0;j<queue.length;j++) for(const k of adj[queue[j]]) {
      if(!visited.has(k)) { visited.add(k);queue.push(k); }
    }
    groups.push(queue.map(k=>points[k].name).sort().join(''));
  }
  return groups.sort();
}
const thresholds=[0,...new Set(complete.flatMap(e=>[e.q-0.25,e.q,e.q+0.25]))];
for(const threshold of thresholds) assert.deepEqual(components(complete,threshold),components(tree,threshold));
assert.deepEqual(components(tree,K),['ABC','DEF']);
assert.equal(complete.filter(e=>e.q<=K).length,6);
assert.equal(tree.filter(e=>e.q<=K).length,4);
assert.deepEqual(tree.filter(e=>e.q>K).map(e=>[points[e.a].name,points[e.b].name,e.q]),[['C','D',16]]);

import {ink,green,blue,red,gray,mid,dot,line,write} from './build.mjs';
const panels=[
  ['All permitted jumps',complete.filter(e=>e.q<=K),'6 edges in two groups'],
  ['Minimum spanning tree',tree,'Remove the long edge'],
  ['Pruned tree',tree.filter(e=>e.q<=K),'4 edges in the same groups']
];
let s='';
for(const [j,[heading,edges,note]] of panels.entries()){
  const center=155+j*315;
  const xy=i=>[center+29*(points[i].x-4),177-29*points[i].y];
  s+=mid(center,30,heading,22,ink,700);
  for(const {a,b,q} of edges){
    s+=line(xy(a),xy(b),q>K?red:a<3?green:blue,3.8,q>K?'7 6':'');
    if(q>K)s+=mid(center,131,'4 > √10',20,red,700);
  }
  for(const [i,p] of points.entries()){
    const [x,y]=xy(i);
    const [dx,dy]=[[-18,7],[-18,7],[0,-17],[0,31],[0,-16],[17,7]][i];
    s+=dot([x,y],7,i<3?green:blue)+mid(x+dx,y+dy,p.name,20,ink,700);
  }
  s+=mid(center,228,note,19);
  if(j<2)s+=line([center+157,54],[center+157,193],'#C7D3DA',1.5);
}
write('astra24-tree.svg',940,246,'Thresholding a minimum spanning tree',
  'Synthetic Euclidean points A(0,0), B(0,2), C(2,1), D(6,1), E(7,3), F(8,0). Removing CD at the square root of ten leaves ABC and DEF, the same groups as all permitted jumps.',s);
console.log({points,edges:complete.length,kruskalWeight,primWeight,thresholdChecks:thresholds.length,displayedK:K,components:components(tree,K)});
