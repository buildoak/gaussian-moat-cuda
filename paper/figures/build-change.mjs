// Keep the endpoints and draw all shortest routes in the two graphs.
// Reflect in the diagonal so that the long direction runs along the page.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {ink,green,gray,red,text,mid,dot,line,write} from './build.mjs';

const bytes=readFileSync(new URL('../../verification/origin-walk/change.json',import.meta.url));
assert.equal(createHash('sha256').update(bytes).digest('hex'),'241ae2466d57dd23343037ae292b1c02080511d73a414f43edc880b4190e45a2');
const {start,end,extra,prime,used,rejected,i,j}=JSON.parse(bytes);
const sub=([x,y],[a,b])=>[x-a,y-b];
const norm=([a,b])=>a*a+b*b;
const zero=[0,0],X=sub(rejected,start),V=sub(end,start);
assert.equal(j-i,114);
assert.equal(i+53,6147977);
assert.deepEqual(extra[53],[X]);
assert.deepEqual(used.at(-1),V);
assert.deepEqual(used[0],zero);
assert(used.every((p,k)=>prime[k].some(q=>norm(sub(p,q))===0)));
assert.deepEqual(used.filter(p=>extra.flat().some(q=>norm(sub(p,q))===0)),[zero,V]);
let body='';
const pt=([x,y])=>[56+1.89*y,315-1.89*x];
function draw(rows,paint,thickness,rad,total) {
  let w=[1];
  assert.deepEqual(rows[0],[zero]);
  assert.deepEqual(rows.at(-1),[V]);
  for (let i=1;i<rows.length;i++){
    const next=rows[i].map(()=>0);
    for(const [a,p] of rows[i-1].entries())for(const [b,q] of rows[i].entries()){
      if(norm(sub(p,q))>36) continue;
      assert(norm(sub(p,q))>0);
      body+=line(pt(p),pt(q),paint,thickness);
      next[b]+=w[a];
    }
    assert(next.every(n=>n>0 && Number.isSafeInteger(n)));
    w=next;
  }
  assert.deepEqual(w,[total]);
  for(const p of rows.flat()) body+=dot(pt(p),rad,paint);
}
draw(extra,red,1.5,2.35,136249344);
draw(prime,'#78b9ae',1.7,2.5,3234816000);
draw(used.map(p=>[p]),green,2.6,3.1,1);
for (const p of [zero,V]) body+=dot(pt(p),6.5,ink,'white',1.4);
const [x,y]=pt(X);
body+=dot(pt(X),10,'white')+line([x-6,y-6],[x+6,y+6],red,3.4)+line([x-6,y+6],[x+6,y-6],red,3.4);
body+=text(x,y+31,'X',20,red,'middle',700);
body+=text(41,321,'U',21,ink,'end',700)+text(765,122,'V',21,ink,'start',700);
body+=text(27,39,'Allow X',19,red,'start',700)+text(27,67,'113 jumps',24,red,'start',700)+text(27,92,'136,249,344 ways',17,ink);
body+=text(778,324,'Primes only',19,green,'end',700)+text(778,352,'114 jumps',24,green,'end',700)+text(778,377,'3,234,816,000 ways',17,ink,'end');
body+=line([442,376],[536.5,376],gray,1.35)+line([442,372],[442,380],gray,1.35)+line([536.5,372],[536.5,380],gray,1.35);
body+=mid(489,365,'50 units',15,gray);
write('change.svg',812,404,'One more jump.',
  'The top routes use the composite X. Below are all the shortest routes on primes, with the one we used picked out in dark green. It shares only U and V with the top routes. The larger coordinate runs to the right.',body);
