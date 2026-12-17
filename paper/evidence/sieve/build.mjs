import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {rows,series,table,xs,ys,print} from './sieve.mjs';

const file=f=>new URL(f,import.meta.url);
const read=f=>readFileSync(file(f),'utf8');
const verify=process.argv[2]==='--check';
assert(process.argv.length===(verify?3:2),'node build.mjs [--check]');

for (const [p,r] of table) {
  for(let t=2;t*t<=p;t++)assert(p%t);
  if(r===null)assert.equal(p%4,3);
  else assert.equal((r*r+1)%p,0);
  for(let a=0;a<p;a++){
    const exact=[];
    for(let b=0;b<p;b++)if((a*a+b*b)%p===0)exact.push(b);
    const actual=rows(a,p);
    assert.deepEqual(exact,actual.sort((x,y)=>x-y));
  }
  for(const a of xs){
    assert.deepEqual(series(a,p),ys.filter(b=>(a*a+b*b)%p===0).reverse());
  }
  assert.equal(series(45,p).includes(1118),p===409);
}
assert.equal((45*45+1118*1118),409*3061);
assert.deepEqual(series(42,5),[1114,1116,1119,1121,1124]);
assert.deepEqual(series(45,409),[1118]);
const html=read('page.html')
  .replace('/* logic */',()=>read('sieve.mjs').split('export function print')[0].replaceAll('export ','').trim())
  .replace('/* page */',()=>read('controls.js').trim());
assert(!/<(?:script|link|iframe|img)\b[^>]*\b(?:src|href)=/.test(html));
for(const [name,data] of [['index.html',html],['positions.svg',print()]]){
  if(verify)assert.equal(read(name),data,'rerun node build.mjs');
  else writeFileSync(file(name),data);
}
console.log('Sieve checked at 4 primes, all residue pairs and 4 × 169 displayed sites.');
