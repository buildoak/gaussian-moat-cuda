// Check the letters in both sizes against the original column sweep.
import {farms,mail,sweep,compact,readAll} from './numbers.mjs';
import assert from 'node:assert/strict';
const rings=[[35,48],...Array.from({length:12},(_,i)=>[35+i,47+i])];
for(const [r,R] of rings) {
  const rows=mail(farms(r,R));
  const states=sweep(rows).slice(1).map(s=>s.yes);
  const short=rows.map(({i,j,letter})=>[i,j,compact(letter)]);
  states.forEach((yes,i)=>assert.equal(readAll(short.filter(([c])=>c<=i),'all'),yes));
  const data=rows.map(({i,j,letter},k)=>[i,j,Buffer.from(letter).toString('hex'),short[k][2]]);
  console.log(JSON.stringify({r,R,states,data}));
}
