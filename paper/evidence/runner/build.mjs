// No npm packages. Rebuild the offline page and check the questions.
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {walk,tip,advance,prime,norm,colour,outline,west,distance} from './data.mjs';
import {shortcut,race,eligible,goals,closeup,westTip,finish,price,testPrices,receipt} from './puzzle.mjs';

const file=n=>new URL(n,import.meta.url);
const read=n=>readFileSync(file(n),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2,'node build.mjs [--check]');
const removed=[];
for(let i=1;i<walk.length-1;i++){
  const m=shortcut(walk,i);
  const [a,b,c]=walk.slice(i-1,i+2);
  assert.deepEqual([a,b,c],[m.a,m.b,m.c]);
  const sum=(BigInt(a[0])-BigInt(c[0]))**2n+(BigInt(a[1])-BigInt(c[1]))**2n;
  assert.equal(BigInt(m.cost),sum);
  if(m.ok)removed.push(i);
  assert.equal(m.ok,sum>0n&&sum<=36n);
  if([1,115,116,117,1424,1425].includes(i))
    for (const erasing of [true,false])
      assert(!/undefined|NaN/.test(closeup(m,prime,erasing)));
}
assert.deepEqual(removed,[116]);
assert.equal(price(116),1310);
for(const change of ['none','first','all']){
  const t=testPrices(change);
  const numbers=walk.map((p,i)=>i).filter(i=>!removed.includes(i));
  assert.equal(t.numbers.length,numbers.length);
  for(const [j,i] of numbers.entries()){
    if(j)assert(distance(walk[numbers[j-1]],walk[i])<=36);
    const value=numbers.length-1-j;
    assert.equal(price(i),value);
    assert.equal(t.numbers[j],value+Number(change==='all'||(change==='first'&&!j)));
  }
  assert.equal(t.anchored,change!=='all');
  assert.equal(t.bad,change==='first'?1:-1);
  assert(!/undefined|NaN/.test(receipt(t)));
}

const matrix=Array.from({length:17},(_,i)=>
  Array.from({length:17},(_,j)=>colour(advance(tip,i-8,j-8))));
const full=westTip(matrix,false);
assert.notEqual(full,westTip(matrix,true));
for(const erased of [true,false]){
  let reachable=0;
  for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++)if(i*i+j*j<=36){
    if(erased&&i===-6&&j===0)continue;
    if(matrix[i+8][j+8])reachable++;
    if(matrix[i+8][j+8]===2)assert(!prime(advance(tip,i,j)));
  }
  assert.equal(reachable,erased?112:113);
}

assert.deepEqual(goals(walk),{F:[39411812,53311083],G:[39411817,53311080],H:[39411816,53311081]});
for (const goal of ['F','G','H']) {
  const p=goals(walk)[goal];
  assert(prime(p)&&norm(p)>66297530**2&&norm(p)<66297531**2);
  assert(!/undefined|NaN/.test(finish(walk,goal)));
  assert(distance(walk[1424],p)>36===(goal!=='F'));
  assert(distance(walk[1425],p)<=36);
  for(let k=0;k<4;k++){
    const r=race(walk,k,goal);
    assert.equal(r.steps,[1424,1309,1308,1308][k]+(goal==='F'?0:1));
    assert.equal(r.best.length,[1,4,1,1][k]);
    assert.deepEqual(r.destination,p);
    assert.equal(eligible(walk,k).length,[1,4,5,5][k]);
    for(const start of r.best){
      assert(prime(start));
      if(k)assert(norm(start)>=(66294370+k)**2&&norm(start)<=(66294376+k)**2&&distance(start,walk[117])<=36);
      const beginning=k===0?[...walk.slice(0,116),walk[117]]:k===1?[start,walk[117]]:[start];
      const route=beginning.concat(walk.slice(118,goal==='F'?1425:1426),[p]);
      assert.equal(route.length,r.steps+1);
      for(const [i,q] of route.entries()){
        if(i)assert(distance(route[i-1],q)>0&&distance(route[i-1],q)<=36);
        if(k)assert(norm(q)>=(66294370+k)**2&&norm(q)<=66297536**2);
      }
    }
  }
}

const head=[
  "'use strict';",
  'const road='+JSON.stringify(walk)+',matrix='+JSON.stringify(matrix)+',tip='+JSON.stringify(tip)+';',
  'const norm='+String(norm)+',x0=39408838,y0=53311120,west='+String(west)+';',
  String(prime),
  read('puzzle.mjs').replaceAll(/^export /gm,''),
  read('read.js')
].join('\n');
const html=read('runner.html').replace('@LANDINGS@',()=>outline(2))
  .replace('@TAKEOFFS@',()=>outline(1)).replace('@ROAD@',()=>'M'+walk.map(west).join('L'))
  .replace('@SCRIPT@',()=>head);
assert(!/@[A-Z]+@|undefined|NaN/.test(html));
assert.equal((html.match(/<\/script>/g)||[]).length,1);
if(check)assert.equal(html,read('index.html'),'Rebuild index.html');
else writeFileSync(file('index.html'),html);
console.log('Checked 1,425 deletions, 113 landings, 12 races and all 21 winning combinations.');
