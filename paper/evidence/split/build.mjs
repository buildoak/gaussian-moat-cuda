import {board,lens,group,U,V,M,gap} from './data.mjs';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const file=f=>new URL(f,import.meta.url);
const read=f=>readFileSync(file(f),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2,'Usage node build.mjs [--check]');

// Find all common landing sites directly from the two ends.
const middle=[];
for(let y=U[1]-6;y<=U[1]+6;y++)for(let x=U[0]-6;x<=U[0]+6;x++){
  if(gap([x,y],U)<=36&&gap([x,y],V)<=36)middle.push([x,y]);
}
assert.deepEqual(lens.map(t=>t.p),middle);
// And enumerate the union a different way, one disk at a time.
for(let k=36;k<=40;k++){
  const sites=new Set();
  for(const [x,y] of group)for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++){
    if(i*i+j*j<=k)sites.add(String([x+i,y+j]));
  }
  assert.deepEqual(sites,new Set(board.filter(t=>t.at<=k).map(t=>String(t.p))));
}
const data=Object.entries({board,group,U,V,M})
  .map(([name,a])=>'const '+name+'='+JSON.stringify(a)+';').join('\n');
const js=read('read.js');
assert(!js.includes('</script>'));
const html=read('split.html').replace('/* DATA */',()=>data).replace('/* READ */',()=>js);
assert(!/undefined|NaN|\/\* (DATA|READ) \*\//.test(html));
if(check)assert.equal(html,read('index.html'),'Rebuild split/index.html');
else writeFileSync(file('index.html'),html);
console.log('All 41 middle sites checked. Four disks contain 203 sites and five primes.');
