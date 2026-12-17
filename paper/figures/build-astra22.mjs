// Original level-search schematic for §2.2. No Gaussian-prime coordinates.
// node paper/figures/build-astra22.mjs
import assert from 'node:assert/strict';

const nodes = [
  {id:'s'},
  {id:'a'}, {id:'b'},
  {id:'c'}, {id:'d'},
  {id:'e'}, {id:'f'},
];
const edges = [[0,1],[0,2],[1,2],[1,3],[1,4],[2,4],[3,4],[3,5],[4,5],[4,6],[5,6]];
const neighbours = i => edges.flatMap(([a,b]) => a===i ? [b] : b===i ? [a] : []);
const distance = Array(nodes.length).fill(Infinity), queue = [0];
distance[0]=0;
for (const u of queue) for (const v of neighbours(u)) {
  if (!Number.isFinite(distance[v])) { distance[v]=distance[u]+1; queue.push(v); }
}
assert.deepEqual(distance,[0,1,1,2,2,3,3]);
assert(edges.every(([a,b])=>Math.abs(distance[a]-distance[b])<=1));
const levels=Array.from({length:4},(_,n)=>new Set(distance.flatMap((d,i)=>d===n?[i]:[])));
function nextLevel(previous,current) {
  return new Set([...current].flatMap(neighbours).filter(v=>!previous.has(v)&&!current.has(v)));
}
for(let n=0;n<4;n++) assert.deepEqual(nextLevel(levels[n-1]??new Set(),levels[n]),levels[n+1]??new Set());
// A history-free implementation gives exactly the same complete component.
let previous=new Set(), current=new Set([0]), visited=[...current];
while(current.size) {
  const next=nextLevel(previous,current);
  visited.push(...next); previous=current; current=next;
}
assert.equal(visited.length,nodes.length);
assert.equal(new Set(visited).size,nodes.length);

import {ink,green,gray,blue,mid,box,dot,line,write} from './build.mjs';

const headings=['Expand level 1','Expand level 2','Expand level 3'];
const results=['Add c and d once each','Add e and f once each','Level 4 is empty. Stop.'];
let s='';
for(let n=1;n<=3;n++){
  const x=46+(n-1)*315;
  const xy=i=>[x+distance[i]*72,!i?142:i%2?103:181];
  s+=mid(x+108,26,headings[n-1],23,ink,700);
  s+=box(x+(n-1)*72-30,43,132,170,'#EAF0F3');
  for(let d=0;d<4;d++)s+=mid(x+72*d,67,d,20,d===n+1?green:ink,700);
  for(const [a,b] of edges){
    const lo=Math.min(distance[a],distance[b]),hi=Math.max(distance[a],distance[b]);
    const discovery=lo===n&&hi===n+1;
    const color=lo<n-1?'#CFD8DD':hi>n+1?'#B8C7D0':discovery?green:gray;
    s+=line(xy(a),xy(b),color,discovery?3.8:2,hi>n+1?'4 5':'');
  }
  for(const [i,{id}] of nodes.entries()){
    const [u,v]=xy(i),d=distance[i];
    if(d<n-1)s+=dot([u,v],18,'#E1E7EA');
    if(d===n-1)s+=dot([u,v],18,gray);
    if(d===n)s+=box(u-18,v-18,36,36,blue);
    if(d===n+1)s+=dot([u,v],18,green)+dot([u,v],22,'none',green,2);
    if(d>n+1)s+=dot([u,v],18,'white',gray,2);
    s+=mid(u,v+7,id,21,d<n-1||d>n+1?gray:'white',700);
  }
  s+=mid(x+108,245,'Hold levels '+(n-1)+' and '+n,20,ink);
  s+=mid(x+108,277,results[n-1],20,n===3?ink:green,700);
}
write('astra22-levels.svg',940,294,'Three successive expansions of a schematic graph',
  'Shading marks two retained levels. Expand the square nodes to find newly ringed vertices in the next column. The third expansion finds no new neighbours.',s);
console.log('Seven vertices, eleven edges, BFS levels [0,1,1,2,2,3,3], no duplicate discoveries and L4 empty.');
