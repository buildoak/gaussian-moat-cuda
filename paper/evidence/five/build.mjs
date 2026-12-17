import {initial,goal,moves,add,height,norm,score,won,tryJump,plot} from './score.mjs';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const file=n=>new URL(n,import.meta.url), read=n=>readFileSync(file(n),'utf8');
const check=process.argv[2]==='--check';
assert(process.argv.length===(check?3:2),'node build.mjs [--check]');

const possible=[];
for(let x=-6;x<=6;++x)for(let y=-6;y<=6;++y){
  const p=[x,y];
  if(norm(p)>36)continue;
  assert(height(p)<=18);
  if(height(p)>=16)possible.push(p);
}
assert.deepEqual(possible.sort(),moves.slice().sort());
assert.deepEqual([height(goal)-height(initial),score(goal)-score(initial)],[70,140]);

function prime(n){
  for(let i=2;i<n;i++)if(n%i===0)return false;
  return n>=2;
}
let tested=0;
const ways=[];
function all(path,record){
  assert(!/NaN|undefined/.test(plot(path)));
  if(path.length===5){
    if(won(path))ways.push(record);
    return;
  }
  for(let j=0;j<moves.length;j++){
    const p=path.at(-1),q=add(p,moves[j]),t=tryJump(path,j);
    ++tested;
    if(!prime(norm(q))){
      assert.deepEqual(t.failed,q);
      assert.equal(t.path,path);
      if(height(q)===85)assert(t.message.includes('5 ×'));
      continue;
    }
    assert.deepEqual(t.path,path.concat([q]));
    assert(score(q)-score(p)<=35);
    all(t.path,record+j);
  }
}
all([initial],'');
assert.deepEqual(ways,['0013','0103','1003']);
const html=read('page.html').replace('/* game */',()=>read('score.mjs').replaceAll('export ','').trim());
assert(!/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)=/.test(html));
if(check)assert.equal(html,read('index.html'),'run node build.mjs');
else writeFileSync(file('index.html'),html);
console.log(tested+' attempts from all possible histories. Three ways to gain 70.');
