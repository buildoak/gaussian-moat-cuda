import assert from 'node:assert/strict';
import {readFileSync, writeFileSync} from 'node:fs';
const file=name=>new URL(name,import.meta.url);
const read=name=>readFileSync(file(name),'utf8');
const check=process.argv.includes('--check');
assert.deepEqual(process.argv.slice(2),check?['--check']:[]);
const data=JSON.parse(read('dots.json'));
assert.equal(data.walks.length,120);
assert.equal(data.p6.length,30);
assert.equal(Object.keys(data.traps).length,6);
assert.equal(data.meeting.trips.length,56);
function render(out,template,script,need){
  const json=JSON.stringify(Object.fromEntries(need.map(k=>[k,data[k]])));
  assert(!json.includes('<'));
  const html=read(template).replace('@@DATA@@',()=>json).replace('@@SCRIPT@@',()=>read(script));
  assert(!html.includes('@@'));
  if(check)assert(read(out)===html,'Rebuild '+out);
  else writeFileSync(file(out),html);
}
render('index.html','page.in','play.js',['layers','letters','p6','walks','traps','edges','goal','start']);
render('pencil/index.html','pencil.in','pencil.js',['meeting','letters']);
console.log('Checked the offline experiments with 120 shortest walks and 56 visits to the representative.');
