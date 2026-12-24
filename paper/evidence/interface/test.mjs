// Exercise the standalone page without a network or browser.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const html=readFileSync(new URL('index.html',import.meta.url),'utf8');
const controls=[], presets=[];
const nodes=new Map();
function node(dataset={}){
  return {dataset,setAttribute(k,v){this[k]=v;},addEventListener(k,f){this[k]=f;}};
}
for(const m of html.matchAll(/ id="(\w+)"/g)){
  assert(!nodes.has(m[1]),'duplicate id '+m[1]);
  nodes.set(m[1],node());
}
for(const m of html.matchAll(/ data-side="(\w+)" data-join="(\d)"/g))controls.push(node({side:m[1],join:m[2]}));
for(const m of html.matchAll(/ data-preset="(\d)"/g))presets.push(node({preset:m[1]}));
assert.equal(controls.length,18);
assert.equal(presets.length,4);
const get=id=>nodes.get(id);
const document={getElementById:get,querySelectorAll:s=>({'[data-join]':controls,'[data-preset]':presets})[s]};
const app=Function('document',html.split('<script>')[1].split('</script>')[0]+
  ';return {answers,cases,distinguish,get:()=>[...old,extra]}')(document);
const click=id=>get(id).click();
function verdict(a,b,w){
  assert.deepEqual(app.get(),[a,b,w]);
  for(const [key,past] of [['A',a],['B',b]]){
    assert.equal(get('answer'+key).textContent,app.answers[past][w]?'Connected':'Separate');
    assert.ok(get('view'+key).innerHTML.includes('id="title'+key+'"'));
    assert.doesNotMatch(get('view'+key).innerHTML,/null|NaN|undefined/);
  }
  for(const el of controls){
    const mask=el.dataset.side==='new'?w:[a,b][el.dataset.side];
    assert.equal(el['aria-pressed'],String(!!(mask&(1<<Number(el.dataset.join)))));
  }
}
verdict(16,0,0);
for(const [i,example] of app.cases.entries()){
  const [a,b]=example;
  presets[i].click();
  verdict(a,b,0);
  const list=app.distinguish(a,b);
  click('choose');
  if(!list.length)assert(get('choose').disabled);
  else {
    for(let j=0;j<list.length+1;j++){
      const w=list[j%list.length];
      verdict(a,b,w);
      assert.notEqual(get('answerA').textContent,get('answerB').textContent);
      click('choose');
    }
  }
  click('clear');
  assert(get('clear').disabled);
  // A Gray code changes a single button for each possible continuation.
  let prev=0;
  for(let j=0;j<64;j++){
    const w=j^(j>>1);
    if(w!==prev)controls.find(b=>b.dataset.side==='new'&&(1<<b.dataset.join)===(w^prev)).click();
    verdict(a,b,w);
    click('check');
    assert(get('detail').textContent.includes('64'));
    prev=w;
  }
}
presets[0].click();
for(const el of controls){
  const state=[16,0,0];
  state[el.dataset.side==='new'?2:Number(el.dataset.side)]^=1<<el.dataset.join;
  el.click();verdict(...state);
  el.click();verdict(16,0,0);
}
console.log('PASS four starting pairs, all 256 continuations, examples, reset, answers and all 18 switches.');
