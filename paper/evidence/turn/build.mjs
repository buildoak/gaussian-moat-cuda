import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {turn,d2} from '../../figures/turn.mjs';

const {layers, pair, rightmost}=turn();
const read = f=>readFileSync(new URL(f,import.meta.url),'utf8');
const html=read('page.html')
  .replace('/* data */',JSON.stringify({layers,pair,rightmost}))
  .replace('/* app */',()=>read('controls.js').trim());
assert(!/<(?:script|link|iframe|img)\b[^>]*\b(?:src|href)=/.test(html));
if(process.argv[2]==='--check'){
  assert(html===read('index.html'),'run node build.mjs to refresh the page');
  let paths=[[[0,0]]];
  for(const layer of layers.slice(1)){
    paths=paths.flatMap(path=>layer.filter(q=>d2(path.at(-1),q)<=34).map(q=>path.concat([q])));
  }
  assert.equal(paths.length,720);
  for(let width=0;width<=18;width++){
    const available=paths.filter(w=>w.every(p=>p[0]>=-49-width));
    assert.equal(available.length,width===18?720:width===17?480:0);
  }
  console.log('All 720 shortest walks checked at each of the 19 margins.');
}else{
  assert.equal(process.argv.length,2,'use node build.mjs [--check]');
  writeFileSync(new URL('index.html',import.meta.url),html);
}
