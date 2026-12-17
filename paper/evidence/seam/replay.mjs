// An independent search, using the full plane for the lower bound and
// varying the maximum permitted norm by one at a time.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const read=name=>readFileSync(new URL(name,import.meta.url),'utf8');
const {resume,handoff,sites}=Function(read('model.js')+';return {resume,handoff,sites}')();
const sq=(x,y)=>x*x+y*y;
function prime(n){
  if(n<2)return false;
  for(let d=2;d*d<=n;d++)if(n%d===0)return false;
  return true;
}
const gp=(a,b)=>a&&b?prime(sq(a,b)):Math.abs(a+b)%4===3&&prime(Math.abs(a+b));
const code=([x,y])=>100*y+x;
const steps=[];
for(let x=-2;x<=2;x++)for(let y=-2;y<=2;y++)if(sq(x,y)>0&&sq(x,y)<=4)steps.push([x,y]);
const oct=[0];
for(let b=1;b<=20;b++)for(let a=0;a<=b;a++)if(sq(a,b)<=400&&gp(a,b))oct.push(code([a,b]));
assert.deepEqual(oct,[...sites].sort((a,b)=>a-b));
function origin(M,fold){
  const paths=new Map([['0,0',[[0,0]]]]);
  for(const path of paths.values()) {
    const [x,y]=path.at(-1);
    for (const [u,v] of steps) {
      const a=x+u,b=y+v;
      if((fold&&(a<0||a>b))||sq(a,b)>M||paths.has([a,b].join(','))||!gp(a,b))continue;
      paths.set([a,b].join(','),[...path,[a,b]]);
    }
  }
  return paths;
}
assert.deepEqual(handoff.marked,[1308]);
const first=origin(256,true).get('8,13');
assert(first);
for(let M=257;M<=400;M++){
  const actual=origin(M,true), all=origin(M,false), run=resume(M,'full');
  assert.equal(all.has('1,16'),M>=373);
  assert.equal(actual.has('1,16'),M>=373);
  for (const v of run.live)
    assert.equal(run.paths.has(v),actual.has([v%100,Math.floor(v/100)].join(',')));
  for (const [k,b] of [['full',M>=373],['seed',true],['drop',false],['links',false]]) {
    const state=resume(M,k);
    assert.equal(state.paths.has(1601),b);
    assert.equal(state.route.length>0,b);
    if(b) {
      assert.equal(state.route.at(-1),1601);
      assert(state.seeds.includes(state.route[0]));
      assert(state.route.every(v=>sites.includes(v)));
      for(const [i,v] of state.route.entries()) if(i) {
        const u=state.route[i-1];
        assert(steps.some(([x,y])=>v===u+100*y+x));
      }
    }
  }
}
const room=new Set(['1,16','2,13','1,14','2,15','4,15','2,17','5,16','5,18']);
const exits=[];
for(const s of room) {
  const [x,y]=s.split(',').map(Number);
  assert(gp(x,y));
  for(const [u,v] of steps){
    const a=x+u,b=y+v;
    if(a>=0&&a<=b&&gp(a,b)&&!room.has(a+','+b))exits.push([x,y,a,b,sq(a,b)]);
  }
}
assert.deepEqual(exits,[[5,18,6,19,397],[5,18,7,18,373]]);
assert.throws(()=>resume(256,'full'));
assert.throws(()=>resume(401,'full'));
assert.throws(()=>resume(373,'broken'));
console.log('Whole plane and octant agree at all 144 limits. Four handoffs at each. Exactly two exits.');
