import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {turn,d2,norm} from '../../figures/turn.mjs';

const {layers, pair, rightmost,E}=turn();
const read = f=>readFileSync(new URL(f,import.meta.url),'utf8');
const html=read('page.html')
  .replace('/* data */',JSON.stringify({layers,pair,rightmost,E}))
  .replace('/* app */',()=>read('controls.js').trim());
assert(!/<(?:script|link|iframe|img)\b[^>]*\b(?:src|href)=/.test(html));
if(process.argv[2]==='--check'){
  assert(html===read('index.html'),'run node build.mjs to refresh the page');
  let paths=[[[0,0]]];
  for(const layer of layers.slice(1)){
    paths=paths.flatMap(path=>layer.filter(q=>d2(path.at(-1),q)<=34).map(q=>path.concat([q])));
  }
  assert.equal(paths.length,720);
  const joint=new Map();
  for(const [i,p] of paths.entries()){
    let steps=0,longest=0,total=0;
    const width=-49-Math.min(...p.map(([x])=>x));
    for(let j=0;j<43;j++){
      if(norm(p[j])<norm(p[j+1])){
        total++;longest=Math.max(longest,++steps);
      }else steps=0;
    }
    const key=width+','+total;
    joint.set(key,(joint.get(key)??0)+1);
    assert(longest>=5 && longest<=7 && (total!==11||longest===5));
    if(i===2)assert.deepEqual([width,total,longest],[17,11,5]);
    if(i===561)assert.deepEqual([width,total,longest],[17,14,7]);
  }
  assert.equal(joint.size,8);
  for(const width of [17,18]){
    assert.deepEqual([11,12,13,14].map(t=>joint.get(width+','+t)),
       width===17?[90,210,150,30]:[45,105,75,15]);
  }
  for(let width=0;width<=18;width++){
    const available=paths.filter(w=>w.every(p=>p[0]>=-49-width));
    assert.equal(available.length,width===18?720:width===17?480:0);
  }
  console.log('All 720 shortest walks checked at each of the 19 margins.');
}else{
  assert.equal(process.argv.length,2,'use node build.mjs [--check]');
  writeFileSync(new URL('index.html',import.meta.url),html);
}
