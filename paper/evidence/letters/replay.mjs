// Compare every report with a second construction and every intermediate
// live partition with a direct flood over all the primes seen so far.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';

const read=f=>readFileSync(new URL(f,import.meta.url),'utf8');
const {farms,mail,sweep,decode,lettersOnly}=Function(read('model.js')+';return {farms,mail,sweep,decode,lettersOnly}')();
const sha=b=>createHash('sha256').update(b).digest('hex');
const prime=Array(58*58+1).fill(true);
prime[0]=prime[1]=false;
for(let p=2;p<=58;p++) if(prime[p]) for(let m=p*p;m<prime.length;m+=p)prime[m]=false;
// Base 100, so sorting the keys gives the order of a row-by-row bitmap.
const x=p=>p%100,y=p=>Math.floor(p/100), key=(a,b)=>b*100+a;
const N=p=>x(p)**2+y(p)**2;
const swap=p=>key(y(p),x(p));
const steps=[];
for(let i=-2;i<=2;i++)for(let j=-2;j<=2;j++)
  if((i||j)&&i*i+j*j<=4)steps.push(key(i,j));
assert.equal(steps.length,12);
function flood(points,r,R) {
  const free=new Set(points), index=new Map(), marks=[], sets=[];
  for (const first of points) if (free.delete(first)) {
    const todo=[first];
    let flag=0;
    for (const p of todo) {
      index.set(p,sets.length+1);
      if(N(p)<=(r+2)**2)flag|=1;
      if(N(p)>=(R-2)**2)flag|=2;
      for(const d of steps) if(free.delete(p+d))todo.push(p+d);
    }
    sets.push(todo);marks.push(flag);
  }
  return {sets,index,marks};
}
const asc=(a,b)=>a-b;
const sorted=g=>[...g].sort(asc);
const perm=rows=>rows.map(z=>z.map(p=>key(p.x,p.y)).sort(asc));
function direct(i,j,points,r,R){
  const groups=flood(sorted(points),r,R);
  const strips=[p=>y(p)-5*j,p=>y(p)-5*(j+1),p=>x(p)-5*i,p=>x(p)-5*(i+1)];
  const faces=strips.map((off,f)=>{
    const ids=[...points].filter(p=>Math.abs(off(p))<=2);
    ids.sort(f<2?(a,b)=>swap(a)-swap(b):asc);
    return flood(ids,r,R).sets;
  });
  const labels=faces.flatMap(ports=>ports.map(port=>groups.index.get(port[0])));
  const wire=new Uint8Array(256);
  wire.set(faces.map(port=>port.length));
  wire.set(labels,4);
  groups.marks.forEach((mark,i)=>{
    if(mark&1)wire[196+Math.floor(i/8)]+=2**(i%8);
    if(mark&2)wire[212+Math.floor(i/8)]+=2**(i%8);
  });
  if(!groups.sets.length)wire[228]=2;
  return {groups,faces,wire};
}
const ringList=[[35,48],...Array.from({length:12},(_,i)=>[35+i,47+i])];
let reports=0, prefixes=0, ports=0;
const keep=new Map();
for (const [r,R] of ringList) {
  const cells=new Set(), dots=[];
  for(let a=0;a<=R;a++)for(let b=a;b<=R;b++){
    const k=key(a,b);
    if(N(k)<r*r || N(k)>R*R)continue;
    if(a?prime[N(k)]:b%4===3&&prime[b])dots.push(k);
    for (const u of [a,a-1])for (const v of [b,b-1])
      if(u>=0) cells.add(key(Math.floor(u/5),Math.floor(v/5)));
  }
  const tiles=farms(r,R);
  assert.deepEqual(tiles.map(t=>key(t.i,t.j)).sort(asc),sorted(cells));
  const reference=new Map();
  for(const t of tiles){
    const ps=dots.filter(p=>Math.abs(2*x(p)-10*t.i-5)<=9 &&
                            Math.abs(2*y(p)-10*t.j-5)<=9);
    const a=direct(t.i,t.j,ps,r,R);
    reference.set(key(t.i,t.j),a);
    assert.deepEqual(a.wire,t.letter);
    assert.deepEqual(a.groups.sets.map(sorted),perm(t.groups));
    assert.deepEqual(a.faces.map(g=>g.map(sorted)),t.faces.map(perm));
    for (const f of a.faces)ports+=f.length;
    reports++;
  }
  const incoming=mail(tiles);
  const saved=sweep(incoming);
  // Throw away the jobs. No coordinates, reordered input rows.
  const plain=incoming.map(({i,j,letter})=>({i,j,letter:Uint8Array.from(letter)})).reverse();
  assert.deepEqual(sweep(plain),saved);
  const all=new Set();
  for (const s of saved.slice(1)) {
    const rows=sorted(cells).filter(k=>x(k)===s.i);
    for(const k of rows)for(const p of reference.get(k).groups.index.keys())all.add(p);
    const whole=flood([...all],r,R);
    const names=new Map(), marks=[], right=new Map();
    for(const k of rows) {
      right.set(y(k),reference.get(k).faces[3].map(port=>{
        const g=whole.index.get(port[0]);
        assert(port.every(p=>whole.index.get(p)===g));
        if(!names.has(g)){
          marks.push(whole.marks[g-1]);names.set(g,marks.length);
        }
        return names.get(g);
      }));
    }
    assert.deepEqual({right,marks,yes:whole.marks.includes(3),i:s.i},s);
    prefixes++;
  }
  assert.deepEqual(sorted(all),sorted(dots));
  assert.equal(saved.at(-1).yes,(r===35&&R===47)||r>=43);
  if (r===35) keep.set(R,{tiles,saved});
}
const narrow=keep.get(47),wide=keep.get(48);
function letters(run,i) {return run.tiles.find(t=>t.i===i&&t.j===7).letter;}
for(const i of [2,3]) {
  const a=letters(narrow,i), b=letters(wide,i);
  assert.deepEqual(Array.from(a).flatMap((v,k)=>v===b[k]?[]:[k]),[212]);
  assert.equal(a[212],i===2?4:10);assert.equal(b[212],0);
  console.log('tile',i,7,'radius 47',sha(a),'radius 48',sha(b));
}
const s=narrow.saved[5],t=wide.saved[5];
assert.equal(s.i,4);assert.equal(t.i,4);
assert.deepEqual(s.right,t.right);
assert.deepEqual(s.marks,t.marks);
assert.deepEqual(s.marks,[1,0,0,1,2]);
assert.deepEqual([...s.right.values()],[[1],[1,2,3],[1,2,3,4],[4,5],[5]]);
assert.deepEqual(narrow.saved.slice(1).map(x=>Number(x.yes)),[0,0,0,1,1,1,1]);
assert(!wide.saved.some(x=>x.yes));
assert(!narrow.saved.slice(5).some(x=>x.marks.includes(3)));
assert.equal(narrow.tiles.length,28);
for(const [chosen,others,found,count] of [
  ['AB',false,true,2],['ACD',false,true,3],
  ['BCD',true,false,27],['AD',true,false,26],['AC',true,false,26]
]) assert.deepEqual(lettersOnly(narrow,chosen,others),{found,count});
// Every other family is sandwiched between these extremes for the same four addresses.
for(let mask=0;mask<16;mask++) {
  const chosen=Array.from('ABCD').filter((_,k)=>(mask>>k)&1);
  const [a,b,c,d]=Array.from('ABCD',x=>chosen.includes(x));
  for(const others of [false,true]){
    assert.equal(lettersOnly(narrow,chosen,others).found,a && (b || (c && d)));
    assert.equal(lettersOnly(wide,chosen,others).found,false);
  }
}
console.log('28 reports, two minimal ways through. A with B, or A with C and D.');
for(const [k,v] of [[0,194],[4,0],[4,129],[228,1]]) {
  const z=letters(narrow,3).slice();z[k]=v;
  assert.throws(()=>decode(z));
}
const bad=mail(narrow.tiles);
bad.find(t=>t.i===3&&t.j===7).letter[2]--;
assert.throws(()=>sweep(bad),/unmatched lists/);
console.log(ringList.length,'rings,',reports,'letters,',ports,'port entries,',prefixes,'prefix searches. Five malformed inputs rejected.');
