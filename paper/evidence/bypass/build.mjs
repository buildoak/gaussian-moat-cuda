import {readFileSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {Script} from 'node:vm';
import assert from 'node:assert/strict';
import {book,readNumber,picture} from './routes.mjs';

const file=n=>new URL(n,import.meta.url), read=n=>readFileSync(file(n),'utf8');
const data=read('../../../verification/origin-walk/bypass.json');
assert.equal(createHash('sha256').update(data).digest('hex'),
    '545cc92129bc21755cc2d595c215e962f7374f9873353d6d568e4ee41135ebbe');
const d=JSON.parse(data), {links,layer,xy,choices,fixed,per_end}=d;
const product=parts=>parts.reduce((p,[,,c])=>p*BigInt(c),1n);
assert.equal(product(choices),4245696000n);
assert.equal(product(choices.filter(([,b])=>b<=56)),109200n);
assert.equal(product(choices.filter(([a])=>a>=56)),38880n);
assert.equal(per_end,Number(product(choices)));
assert.equal(per_end,readNumber('4,245,696,000'));
assert.equal(per_end,readNumber(' 4245696000 '));
for (const x of ['','NaN','0','4.1','0x123','1 2','2,04','-1','1e3','00','4,245,696,0']) {
  assert.equal(readNumber(x),null);
}
for (const [i,[x,y]] of xy.entries()) {
  const next=[];
  for (const [j,[u,v]] of xy.entries()) {
    if (layer[j]===layer[i]+1 && (x-u)**2+(y-v)**2<=36) next.push(j);
  }
  assert.deepEqual(links[i],next);
  if (i && layer[i]===layer[i-1]) {
    const [u,v]=xy[i-1];
    assert(u<x || u===x && v<y);
  }
}
function enumerate(i,stop) {
  if (layer[i]===stop) return [[i]];
  return links[i].flatMap(j=>enumerate(j,stop).map(r=>[i,...r]));
}
const routes=choices.map(([a,b,k])=>{
  assert(fixed.includes(a) && fixed.includes(b));
  const paths=enumerate(layer.indexOf(a),b);
  assert.equal(paths.length,k);
  return paths;
});
const samples=new Set([1,178,123,38880,38881,6147977,2**31-1,2**31,2**31+1,per_end]);
for (const [i,[,,k]] of choices.entries()) {
  const step=Number(product(choices.slice(i+1)));
  for (let j=0;j<k;++j) {
    samples.add(1+j*step);
    samples.add((j+1)*step);
    samples.add(per_end-j*step);
  }
}
let options=0;
for (const goal of [0,1]) {
  const {total,route,number,stretch}=book(d,goal);
  assert.equal(per_end,total);
  for (const q of [0,-1,0.25,NaN,total+1,Infinity]) assert.throws(()=>route(q));
  assert.throws(()=>number(route(1).reverse()));
  for (const n of samples) {
    const u=route(n);
    assert.equal(number(u),n);
    assert.deepEqual(xy[u[56]],[167,41]);
    const alternative=book(d,1-goal).route(n);
    assert.deepEqual(u.slice(0,-1),alternative.slice(0,-1));
    let direct=0n;
    for (const [i,[a,b,k]] of choices.entries()) {
      const part=stretch(n,i);
      const seq=routes[i];
      const index=seq.findIndex(path=>path.every((v,j)=>v===u[a+j]));
      assert(index>=0);
      direct=direct*BigInt(k)+BigInt(index);
      assert.equal(index,part.option);
      if ([1,2**31,total].includes(n)) {
        for (let j=0;j<k;++j) {
          const w=route(part.select(j));
          assert.deepEqual(w.slice(0,a+1),u.slice(0,a+1));
          assert.deepEqual(w.slice(b),u.slice(b));
          assert.deepEqual(w.slice(a,b+1),seq[j]);
          assert.equal(number(w),part.select(j));
          for (const detail of [false,true]) {
            const svg=picture(d,stretch(part.select(j),i),detail);
            assert(!/undefined|NaN|Infinity/.test(svg));
            assert(svg.includes('<circle') && svg.includes('<path'));
          }
          options++;
        }
      }
    }
    assert.equal(direct+1n,BigInt(n));
  }
}

const page=read('page.html').replace('/* model */',()=>read('routes.mjs').replaceAll('export ','').trim())
  .replace('/* data */',()=>data.trim());
assert(!/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)=/.test(page));
new Script(page.match(/<script>([\s\S]*?)<\/script>/)[1]);
if (process.argv[2]==='--check' && process.argv.length===3) assert(page===read('index.html'),'Run node build.mjs');
else if (process.argv.length===2) writeFileSync(file('index.html'),page);
else throw Error('Usage: node build.mjs [--check]');
console.log(samples.size+' numbers at each end. '+options+' individual changes. Four bytes suffice.');
