import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const here=name=>new URL(name,import.meta.url);
const read=name=>readFileSync(here(name),'utf8');
const model=read('model.js'), controls=read('controls.js');
const {allCodes,code,answers,cases,picture,buttons,graphs,distinguish}=Function(
  model+';return {allCodes,code,answers,cases,picture,buttons,graphs,distinguish}')();
const test=[0,1,2,4,8,1|8];
const names=['s','t','U','V'];
const probe=g=>test.map(w=>+answers[g][w]).join('');
assert.equal(allCodes.length,11);
for(const a of graphs)for(const b of graphs){
  const d=distinguish(a,b);
  assert.equal(code(a)===code(b),d.length===0);
  assert.equal(probe(a)===probe(b),d.length===0);
  assert(d.every(w=>answers[a][w]!==answers[b][w]));
}
assert.deepEqual(cases.map(([a,b])=>!!distinguish(a,b).length),[true,false,true,false]);
const rows=allCodes.map(s=>{
  const cells=s==='0000'?'<td colspan="2">Already connected</td>':
    '<td>'+names[s[2]]+'</td><td>'+names[s[3]]+'</td>';
  return '<tr>'+cells+'<td>'+probe(graphs.find(g=>code(g)===s)).split('').join(' ')+'</td></tr>';
});
const presets=cases.map((c,i)=>'<button type="button" data-preset="'+i+'" aria-pressed="'+(i===0)+'">'+c[2]+'</button>');
const inserts={A:picture(16,0,'A'),B:picture(0,0,'B'),QUESTION:cases[0][3],
  CASES:presets.join(''),EXTRA:buttons('new',0),OLD0:buttons(0,16),OLD1:buttons(1,0),ROWS:rows.join('\n')};
const html=read('page.html').replace(/<!--([A-Z0-9]+)-->/g,(_,key)=>inserts[key])
  .replace('/*SCRIPT*/',()=>model+'\n'+controls);
assert(!/undefined|NaN|<!--|\b(?:src|href)=/.test(html));
if(process.argv.includes('--check'))assert.equal(html,read('index.html'));
else writeFileSync(here('index.html'),html);
console.log('PASS 64 graphs, 64 continuations each, 11 messages. Six tests distinguish all eleven.');
