// Read the very table checked in Lean. No web requests or floating
// point tests for primality. The largest norm is less than 2^53.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const input=f=>readFileSync(new URL('../../../formal/island/shore/'+f,import.meta.url),'utf8');
const code=input('Pebble.lean');
const rows=JSON.parse(code.match(/def table : List Nat :=\s*(\[[\s\S]*?\])/)[1]);
const path=input('exit.txt').trim().split('\n').map(l=>l.split(' ').map(Number));
export const [U,V]=path.slice(-2),M=[1475,66900094];
export const gap=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
export const group=[V,[1469,66900090],[1470,66900089],[1472,66900093]];
assert.equal(rows.length,289);
assert.equal(path.length,1606);
assert.deepEqual(path[0],[0,66903163]);
assert.deepEqual([U,V],[[1479,66900094],[1473,66900092]]);
assert(path.slice(1,-1).every((p,i)=>0<gap(p,path[i])&&gap(p,path[i])<=36));
assert.equal(gap(U,V),40);
assert.equal(gap(U,M),16);
assert.equal(gap(M,V),8);

function trial(n){
  assert(Number.isSafeInteger(n)&&n>3&&n%2&&n%3);
  for(let a=5;a*a<=n;a+=6)if(n%a===0||n%(a+2)===0)return false;
  return true;
}

export const board=[];
for(const [i,d] of rows.entries()){
  const p=[1463+i%17,66900083+Math.floor(i/17)], [x,y]=p;
  const at=Math.min(...group.map(q=>gap(p,q)));
  const n=x*x+y*y;
  assert(Number.isSafeInteger(n));
  if(at>40){assert.equal(d,0);continue;}
  if(d===1){
    assert([...group,U].some(q=>gap(p,q)===0));
    assert(trial(n));
  }else assert(d>1&&d<n&&BigInt(n)%BigInt(d)===0n);
  const a=gap(U,p), b=gap(p,V);
  board.push({p,d,n,at,a,b});
}
export const lens=board.filter(t=>t.a<=36&&t.b<=36);
assert.equal(board.length,203);
assert.equal(lens.length,41);
assert(lens.every(t=>t.d>1));
assert.equal(board.filter(t=>t.d===1).length,5);
assert.deepEqual(group.map(z=>gap(U,z)),[40,116,106,50]);
for(const p of group)for(const q of group)assert(gap(p,q)<=20);
const middle=lens.find(t=>gap(t.p,M)===0);
assert.equal(middle.n,4475622579384461);
assert.equal(middle.d,66288109);
assert.equal(middle.n/middle.d,67517729);
assert.equal(Math.max(...board.map(t=>t.d)),middle.d);
assert(trial(middle.d)&&trial(middle.n/middle.d));
assert.deepEqual([36,37,38,39,40].map(k=>board.filter(t=>t.at<=k).length),
                 [187,195,195,195,203]);
