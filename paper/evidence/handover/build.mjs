// Compile the experiment without dependencies. Recover the twenty
// bottlenecks independently by minimax closure.
import {survey} from './survey.mjs';
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
const url=path=>new URL(path,import.meta.url);
const read=path=>readFileSync(url(path),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2);
const {choices,three,dots,strip,T,U,start,end,cost,ports}=survey();
assert.deepEqual([dots.length,T.length,U.length,strip.length],[23,18,15,10]);
assert.deepEqual(ports.map(s=>s.size),[3,3,4]);
assert.deepEqual([three.changes,three.walk.length,three.K],[[1,5,10],12,10]);

function close(land){
  const dist=land.map(p=>land.map(q=>cost(p,q)));
  for(let k=0;k<land.length;k++)for(const a of dist)
    for(let j=0;j<land.length;j++)a[j]=Math.min(a[j],Math.max(a[k],dist[k][j]));
  return (p,q)=>dist[land.indexOf(p)][land.indexOf(q)];
}
const left=close(T),right=close(U);
assert.equal(close(dots)(start,end),three.K);
assert.deepEqual(choices.map(c=>[...c.p,c.left.K,c.right.K]),[
  [8600,8657,2,16], [8603,8658,10,16], [8606,8659,10,16],
  [8600,8663,26,16], [8602,8663,26,16], [8605,8664,26,16],
  [8602,8667,26,10], [8603,8668,26,10], [8605,8668,26,10], [8600,8669,26,10],
]);
for(const c of choices){
  assert.equal(left(start,c.p),c.left.K);
  assert.equal(right(c.p,end),c.right.K);
  assert.equal(c.walk[c.changes[0]],c.p);
}
for(const {walk,changes,K} of [...choices,three]){
  assert(walk[0]===start&&walk.at(-1)===end);
  let max=0;
  for(let i=1;i<walk.length;i++){
    const land=changes.filter(x=>x<i).length%2?U:T;
    assert(land.includes(walk[i-1])&&land.includes(walk[i])&&walk[i-1]!==walk[i]);
    max=Math.max(max,cost(walk[i-1],walk[i]));
  }
  assert.equal(max,K);
}
const html=read('experiment.html')
  .replace('/* SURVEY */',()=>read('survey.mjs').replace('export function survey','function survey'))
  .replace('/* READ */',()=>read('read.js'));
assert(!/\/\* (?:READ|SURVEY) \*\//.test(html));
if(check)assert.equal(html,read('index.html'),'Rebuild handover/index.html');
else writeFileSync(url('index.html'),html);
console.log('10 possible meetings. Both prices for each match minimax closure and the table.');
console.log('Changing hands once costs 16 or 26. Three changes bring it down to 10.');
