// All coordinates are offsets from the last prime of the original route.
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {passes,tip,sq} from './last-four.mjs';

export const unit=10n**12n;
export const norm=([x,y])=>BigInt(tip[0]+x)**2n+BigInt(tip[1]+y)**2n;
const key=p=>p.join(',');
function read(name,sha) {
  const raw=fs.readFileSync(new URL('../../verification/direct-walk/'+name,import.meta.url));
  assert.equal(createHash('sha256').update(raw).digest('hex'),sha);
  return JSON.parse(raw);
}

function sqrt(n) {
  let x=n;
  for(let y=(x+1n)/2n; y<x; y=(x+n/x)/2n)x=y;
  return x;
}

export function tick(p) {
  // Floor of 10^12 times the additional width beyond 184847.
  const n=norm(p);
  const whole=(n+40n)*unit**2n;
  const rad=160n*n*unit**4n;
  const a=sqrt(whole+sqrt(rad));
  const b=a+1n;
  assert(a*a>whole && (a*a-whole)**2n < rad && rad < (b*b-whole)**2n);
  return Number(a-855184848n*unit);
}

export function recover() {
  const file=read('k40.json','f2df7b2f58088584ad39a6a0cda95a96715081ebd4cf5a31665e2455e0576a92');
  const side=read('last-metre.json','454985ce031e34fe230c3a9fc050a434379595e790a16dde157388e9a941c861');
  const T=file.path.slice(-21).map(({a,b})=>[a-tip[0],b-tip[1]]);
  const {F_to_G:common,G_to_U:U,G_to_V:V}=side;
  assert.deepEqual(side.offsets_from,tip);
  assert.deepEqual(T[0],common[0]);
  assert.deepEqual(common.at(-1),U[0]);
  assert.deepEqual(common.at(-1),V[0]);
  assert.deepEqual([T,common,U,V].map(a=>a.length-1),[20,23,12,6]);
  assert.deepEqual([T,U,V].map(a=>a.at(-1)),[[0,0],[41,-41],[56,-56]]);
  const ends=[T,U,V].map(a=>tick(a.at(-1)));
  assert.deepEqual(ends,[915494814941,427444735786,248890810952]);
  const seen = new Set();
  for(const seq of [T,common,U,V]) {
    seq.forEach((p,i)=>{
      assert(p.every(Number.isSafeInteger));
      const n=norm(p);
      assert(n>=855000001n**2n && n<=855184848n**2n && passes(n));
      if(i)assert(sq(p,seq[i-1])>0 && sq(p,seq[i-1])<=40);
      seen.add(key(p));
    });
  }
  assert.equal(seen.size,62);
  const earlier=file.path.slice(0,-21);
  for(const {a,b} of earlier)assert(!seen.has(key([a-tip[0],b-tip[1]])));
  return {T,common,U,V,ends};
}
