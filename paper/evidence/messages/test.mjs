import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const html=readFileSync(new URL('index.html',import.meta.url),'utf8');
const nodes=new Map();
for(const [,id] of html.matchAll(/ id="(\w+)"/g)){
  assert(!nodes.has(id),id);
  nodes.set(id,{dataset:{},addEventListener(k,v){this[k]=v;},setAttribute(k,v){this[k]=v;}});
}
const get=id=>nodes.get(id),doc={getElementById:get};
const code=html.split('<script>')[1].split('</script>')[0];
const app=Function('document',code.replace('\nexperiment(document,','\nreturn experiment(document,'))(doc);

assert.equal(app.letters.length,33);
assert.equal(get('lists').dataset.mode,'all');
for(const button of ['middle','split','one','middle','all','one','split','all']){
  get(button).click();
  assert.equal(get(button)['aria-pressed'],'true');
  assert.equal(get('lists').dataset.mode,button);
  const hidden=button==='middle'||button==='split';
  assert.equal(get('lost').display,hidden?'inline':'none');
  assert.equal(get('linkWord').display,hidden?'none':'inline');
  assert.equal(get('linkLine').display,get('linkWord').display);
  assert.equal(get('answer').dataset.yes,String(button!=='split'));
}
for(const name of ['T','U']) {
  get(name).click();
  const names=[];
  for(const g of app.pair[name].raw)if(!names.includes(g))names.push(g);
  for(let i=1;i<=16;i++){
    get('position').input({target:{value:String(i)}});
    assert.equal(get('p'+i).dataset.state,'now');
    for(let k=1;k<=16;k++){
      assert.equal(get('g'+k).textContent,app.pair[name].raw[k-1]);
      assert.equal(get('x'+k).textContent,k<=i?names.indexOf(app.pair[name].raw[k-1])+2:'·');
    }
    assert.equal(get('back').disabled,i===1);
    assert.equal(get('next').disabled,i===16);
  }
  get('join').click();
  assert.equal(get('place').textContent,7);
  get('back').click();
  assert.equal(get('place').textContent,6);
  get('next').click();
  assert.equal(get('place').textContent,7);
  get('finish').click();
  assert.equal(get('place').textContent,16);
  assert(get('formula').textContent.endsWith(' = 0'));
}
// Derive Bell numbers by choosing the block of the last element.
const bell=[1n];
for(let n=0;n<194;n++){
  let next=0n,c=1n;
  for(let j=0;j<=n;j++) {
    next+=c*bell[j];c=(c*BigInt(n-j))/BigInt(j+1);
  }
  bell.push(next);
}
let total=1n;
for(let n=0;n<=192;n++) {
  get('contacts').input({target:{value:String(n)}});
  const m=bell[n+2]-bell[n+1]+1n;
  assert.equal(get('m').textContent,m.toLocaleString('en-US'));
  assert.equal(parseInt(get('bits').textContent),(m-1n).toString(2).length);
  total+=m*BigInt(n+1)*BigInt(n+2)*BigInt(n+3)/6n;
}
assert(2n**902n<total && total<2n**903n);
for(const n of [2,16,192]){
  get('n'+n).click();
  assert.equal(get('contacts').value,String(n));
}
console.log('PASS every step in both captured lists, all 193 counts and each edit to the group names.');
