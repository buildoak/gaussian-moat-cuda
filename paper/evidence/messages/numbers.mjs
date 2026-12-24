// Produce numbers using the ordinary 256-byte tile reports.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8');
export const {farms,decode,mail,sweep}=Function(read('../letters/model.js')+';return {farms,decode,mail,sweep}')();
export const {D,M,base,readLetter,readAll,readNames}=Function(read('read.js')+';return {D,M,base,readLetter,readAll,readNames}')();

export function writeNames(xs) {
  if(xs===null)throw new Error('need size to send yes');
  let b=2,k=0n;
  for(const [i,x] of xs.entries()){
    assert(Number.isInteger(x) && x>=0 && x<=b);
    k+=BigInt(x)*D(xs.length-i-1,b);
    if(x===b)b++;
  }
  return k;
}

export function rename(xs, mark=()=>0) {
  const names=new Map();
  return xs.map(x=>{
    const m=mark(x);
    if(m===1||m===2)return m-1;
    if(!names.has(x))names.set(x,names.size+2);
    return names.get(x);
  });
}

export function compact(letter) {
  if(letter[228]&1)return '0'.repeat(226);
  const {lists,mark}=decode(letter);
  const xs=lists.flat(), n=xs.length;
  const [a,b,c]=lists.map(l=>l.length);
  let index=c;
  for(let i=0;i<a;i++)index+=(n-i+1)*(n-i+2)/2;
  for(let j=0;j<b;j++)index+=n-a-j+1;
  const yes=letter.slice(196,212).some((m,i)=>m&letter[212+i]);
  const names=rename(xs,mark);
  const id=base[n]+M(n)*BigInt(index)+(yes?D(n,2):writeNames(names));
  const h=id.toString(16).padStart(226,'0');
  const out=readLetter(h);
  assert.equal(out.yes,yes);
  assert.deepEqual(out.lists.map(q=>q.length),Array.from(letter.slice(0,4)));
  if(!yes) assert.deepEqual(out.lists.flat(),names);
  return h;
}
