import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8');
const {experiment,changes}=Function(read('../letters/model.js')+'\n'+read('readings.js')+
  '\nreturn {experiment,changes}')();
const ref=JSON.parse(execFileSync(process.env.PYTHON||'python3',['-B',fileURLToPath(new URL('check.py',import.meta.url)),'--json'],{encoding:'utf8'}));
const a=experiment(null), b=experiment([19,46]);
assert.equal(ref.sha256,'41aa7d5185e797c6610083d7ad5becb09150c10033acf3a7319e5960e5b7bdac');
assert.deepEqual(a.sites,ref.sites);
assert.deepEqual(b.sites,a.sites.filter(([x,y])=>x!==19||y!==46));
for(const [k,e] of [a,b].entries()){
  assert.deepEqual(e.letters.map(t=>[t.i,t.j]),ref.jobs);
  assert.deepEqual(e.path,ref.walks[k]);
  const bytes=e.letters.map(t=>Buffer.from(t.letter));
  assert.deepEqual(bytes.map(x=>x.toString('hex')),ref.records);
  assert.equal(createHash('sha256').update(Buffer.concat(bytes)).digest('hex'),ref.sha256);
}
const pins=changes(a,b);
assert.equal(pins.flat().length,0);
for(let i=0;i<a.letters.length;i++) {
  const t=a.tiles[i], other=b.tiles[i], representatives=h=>h.map(g=>[g[0].x,g[0].y]);
  assert.deepEqual(representatives(t.groups),representatives(other.groups));
  t.faces.forEach((f,k)=>assert.deepEqual(representatives(f),representatives(other.faces[k])));
}
// Control. Cover the only reachable landing on the outer collar.
const c=experiment([20,53]);
assert(!c.yes&&changes(a,c).flat().length);
console.log('Two readings. Five and six jumps. Same 8,704 bytes.',ref.sha256);

// The single HTML file works without a file server or any library.
const html=read('index.html');
const nodes=new Map();
function node(){return {setAttribute(k,v){this[k]=v;},addEventListener(k,v){this[k]=v;}};}
for(const m of html.matchAll(/ id="(\w+)"/g)) {
  assert(!nodes.has(m[1]));
  nodes.set(m[1],node());
}
const buttons=Array.from(html.matchAll(/ data-pin="(\d)"/g),m=>({...node(),number:Number(m[1])}));
assert.deepEqual(buttons.map(b=>b.number),[0,1,2,3,4,5,6]);
const get=k=>nodes.get(k);
const doc={getElementById:get,querySelectorAll:s=>s==='[data-pin]'?buttons:null};
const code=html.split('<script>')[1].split('</script>')[0];
const show=Function('document',code.replace('pinboard(document);','return pinboard(document);'))(doc);
assert.equal(get('length').textContent,'6 jumps');
assert.equal(get('touched').textContent,'0 of 34');
buttons[0].click();
assert.equal(get('details').hidden,true);
assert.equal(get('length').textContent,'5 jumps');
assert.equal(get('original').innerHTML,get('second').innerHTML);
assert.equal(ref.controls.length,6);
for(const [i,{pin,route,diff,sha256}] of ref.controls.entries()){
  const {b,affected}=buttons[i+1].click();
  assert.equal(buttons.filter(t=>t['aria-pressed']==='true').length,1);
  assert.equal(buttons[i+1]['aria-pressed'],'true');
  assert.deepEqual(b.path,route);
  assert.deepEqual(changes(a,b),diff);
  const all=Buffer.concat(b.letters.map(t=>Buffer.from(t.letter)));
  assert.equal(createHash('sha256').update(all).digest('hex'),sha256);
  assert.equal(get('flag').textContent,'Pin at ('+pin.join(', ')+')');
  assert.equal(get('secondwalk').textContent,route.map(p=>'('+p.join(', ')+')').join(' → ')||'No crossing.');
  assert.equal(get('inventory').textContent,'78');
  assert.equal(get('length').textContent,route.length?(route.length-1)+' jumps':'No crossing');
  assert.equal(get('count').textContent,String(diff.flat().length));
  assert.equal(get('verdict').textContent,route.length?'Yes':'No');
  assert.equal(get('details').hidden,false);
  assert.equal((get('edits').innerHTML.match(/<tr>/g)||[]).length,affected.length);
  assert.equal((get('edits').innerHTML.match(/<samp>/g)||[]).length,diff.flat().length);
  assert.doesNotMatch(get('edits').innerHTML+get('second').innerHTML,/undefined|NaN/);
  assert.equal(get('second').innerHTML.includes('<polyline'),b.yes);
}
console.log('Six forbidden landings. All walks, reports, changes and answers agree.');
