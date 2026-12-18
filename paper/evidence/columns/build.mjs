// The page needs no libraries, network connection or web server.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {P,Q,Z,U,V,layers,arcs,one,two,road} from './lines.mjs';
import {screenOfWalks} from './screen.mjs';

const file=name=>new URL(name,import.meta.url);
const read=name=>readFileSync(file(name),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2,'Usage node build.mjs [--check]');

// Check the number of ways of reaching Q by following these arcs, from the end.
const ways=new Map([[String(Q),1]]);
for(const [p,q] of [...arcs].reverse()){
  assert(ways.get(String(q))>0);
  ways.set(String(p),(ways.get(String(p))||0)+ways.get(String(q)));
}
assert.equal(ways.size,73);
assert.equal(ways.get(String(P)),307200);
const {left,right,bands}=screenOfWalks(layers);
for(const [part,offset] of [[left,0],[right,30]]){
  assert.equal(new Set(part.map(route=>JSON.stringify(route))).size,part.length);
  for(const row of part)for(const [i,p] of row.entries()){
    assert(layers[offset+i].includes(p));
    if(i>0)assert(arcs.some(([a,b])=>a===row[i-1]&&b===p));
  }
}
assert.deepEqual([28,29,30,31].map(i=>bands(i).map(b=>b.length)),[[384,256],[640],[480],[240,144,96]]);
assert.equal(ways.get(String(V)),480);
assert.deepEqual(layers[1],[[449,444]]);
assert.equal(road('narrow').length,8427);
assert.equal(road('two').length,8416);
function cut({A,B}){return {A:A.slice(420),B:B.slice(420)}}
const screen=read('screen.mjs').replace('export function screenOfWalks','function screenOfWalks');
const body=read('experiment.html').replace('__PAYLOAD__',
  JSON.stringify({P,Q,Z,U,V,layers,one:cut(one),two:cut(two)})).replace('__SCRIPT__',()=>screen+read('read.js'));
assert(!body.includes('__PAYLOAD__')&&!body.includes('__SCRIPT__'));
if(check)assert.equal(read('index.html'),body);
else writeFileSync(file('index.html'),body);
console.log('Checked the two belts, 73 sites on 307,200 shortest walks and both crossing widths.');
