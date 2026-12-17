// Bundle the slider and all 324 small integer checks into a standalone page.
import {readFileSync as read,writeFileSync as write} from 'node:fs';
import assert from 'node:assert/strict';
import {verify} from '../../figures/last-four.mjs';
const dir=new URL('./',import.meta.url);
const file=s=>new URL(s,dir);
const load=f=>read(file(f),'utf8');

const data=verify();
const app=load('controls.js');
const poster=load('../../figures/last-four.svg');
const html=load('page.html')
  .replace('<!-- poster -->',()=>poster)
  .replace('/* data */',()=>JSON.stringify(data))
  .replace('/* app */',()=>app.trim());
assert(!/<(?:script|link|iframe|img)\b[^>]*\b(?:src|href)=/.test(html));
if(process.argv[2]==='--check'){
  assert(html===load('index.html'),'run node build.mjs to update the page');
  const dir2=new URL('../../../verification/direct-walk/',dir);
  const csv=read(new URL('exit.csv',dir2),'utf8');
  // Even a missing composite must prevent the illustration being built.
  const mutations=[csv.slice(0,csv.trimEnd().lastIndexOf('\n')),
    csv.replace('-9,-13,,269','-9,-13,,2'),csv.replace('-9,-13', '-8,-13'),
    csv.replace(',A,',',C,'),csv.replace(',B,',',,1')];
  for(const mutated of mutations){
    assert.notEqual(csv,mutated);
    assert.throws(()=>verify(mutated));
  }
  for(let k=25;k<=50;k++){
    const outward=data.links.filter(([ab,d])=>d<=k&&'PQ'.includes(ab[1]));
    assert.equal(outward.length, k<40?0:k<50?1:2);
  }
  console.log('All 26 limits and five bad lists checked. The standalone page is current.');
}else{
  assert.equal(process.argv.length,2,'use node build.mjs [--check]');
  write(file('index.html'),html);
  console.log('Wrote index.html with '+data.sites.length+' checked sites.');
}
