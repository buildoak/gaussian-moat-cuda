// Draw any of the original walks and splice in a shortest bypass.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
import {data,experiment} from '../reunion.mjs';

const file=name=>new URL(name,import.meta.url);
const read=name=>readFileSync(file(name),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2,'Usage node build.mjs [--check]');
const script=experiment.toString();
const {get}=Function('return ('+script+')')()(JSON.parse(JSON.stringify(data)));
const counts=[0,0,0,0];
for(let i=1;i<=77568;i++){
  const {old,now,j,options}=get(i);
  const k=[22,23,33,34].indexOf(j);
  assert(k>=0);
  counts[k]++;
  assert.equal(options.length,35-j);
  assert(options.every((v,r)=>v===j+r));
  assert(old.slice(j).every((p,r)=>p===now[j+8+r]));
}
assert.deepEqual(counts,[768,3072,36864,36864]);
assert.deepEqual(get(1).options,[34]);
const html=read('experiment.html')
  .replace('/* MAP */',()=>script+'\nconst data='+JSON.stringify(data)+';')
  .replace('/* READ */',()=>read('read.js'));
assert(!/\/\* (?:MAP|READ) \*\//.test(html));
if(check)assert.equal(html,read('index.html'),'Rebuild reunion/index.html');
else writeFileSync(file('index.html'),html);
console.log('All 77,568 walks. Reunions after 22, 23, 33 and 34 old jumps:',counts.join(', ')+'.');
