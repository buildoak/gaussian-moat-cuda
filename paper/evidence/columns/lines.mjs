// Reconstruct the two belts and the local detour using the first twelve prime bases.
// Heights omit 60,010,000 throughout this file.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {prime,distance} from '../runner/data.mjs';

const ref=name=>JSON.parse(readFileSync(new URL(name,import.meta.url),'utf8'));
export const P=[449,446], Z=[450,451], Q=[449,454], U=[497,428], V=[497,432];
const Y=60010000, norm=([x,y])=>x*x+(Y+y)**2;
const marked=new Map();
export function real(p){
  const [x,y]=p;
  const k=String(p);
  if(marked.has(k))return marked.get(k);
  const n=norm(p);
  assert(Number.isSafeInteger(n) && x>=0 && x<Y+y && n>=60000000**2 && n<=60032768**2);
  let yes;
  if(x===0){
    yes=(Y+y)%4===3;
    for(let d=3;yes&&d*d<=Y+y;d+=2)if((Y+y)%d===0)yes=false;
  }else{
    yes=![2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79,83,89,97]
      .some(d=>n%d===0)&&prime([x,Y+y]);
  }
  marked.set(k,yes);
  return yes;
}
const steps=[];
for(let i=-6;i<=6;i++)for(let j=-6;j<=6;j++)if(i*i+j*j<=40&&(i||j))steps.push([i,j]);
const next=([x,y])=>steps.map(([i,j])=>[x+i,y+j]);
assert.deepEqual([P,Z,Q,U,V].map(real),[true,true,true,true,true]);
assert.deepEqual(next(Z).filter(p=>p[0]<=450 && real(p)),[P,Q]);
assert.deepEqual([distance(P,Z),distance(Q,Z),distance(P,Q),distance(U,V)],[26,10,64,16]);

function belt(end){
  const wide=end===497;
  const lift=(a,sign)=>a.map((y,x)=>{
    for(let d=Math.max(-x,-6);d<=Math.min(6,end-x);d++){
      const v=a[x+d]+sign*Math.floor(Math.sqrt(40-d*d));
      if(sign*(v-y)>0)y=v;
    }
    return y;
  });
  function* strip(a,b){
    for(let x=0;x<=end;x++)for(let y=a[x]+1;y<=b[x];y++)yield [x,y];
  }
  const keep=wide?[Z,V]:[Z];
  const a=Array(end+1).fill(407);
  for(;;){
    let changed=false;
    const b=lift(a,1);
    assert(Math.max(...b)<=470);
    for(const p of strip(a,b))if(real(p)&&!keep.some(q=>distance(p,q)===0)){
      a[p[0]]=p[1];changed=true;
    }
    if(changed)continue;
    const aa=lift(b,-1), sites=[...strip(aa,b)];
    assert.deepEqual(lift(aa,1),b);
    assert.equal(sites.length,wide?4478:4112);
    assert.deepEqual(sites.filter(real),keep);
    if(wide){
      assert.deepEqual(next(V).filter(([x,y])=>x<=end&&y<=aa[x]&&real([x,y])),[U]);
    }else{
      assert.deepEqual({A:aa.map(y=>y+Y),B:b.map(y=>y+Y)},ref('boundary.json'));
      assert(P[1]<=aa[P[0]]&&Q[1]>b[Q[0]]);
    }
    return {end,A:aa,B:b};
  }
}
export const one=belt(450), two=belt(497);
assert.deepEqual(two.A.slice(0,451),one.A);
assert.deepEqual(two.B.slice(0,451),one.B.map((y,x)=>x===450?y+1:y));
assert.equal(two.A[452],447);
assert.equal(two.B[450],453);
assert.equal(norm([450,453])%9241,0);

// Reverse the shortest paths through predecessors. Each layer has one more jump than the previous one.
function detour(){
  const seen=new Map(), queue=[];
  function add(p,d){
    const v={p,d,back:[],ways:0};
    queue.push(v);seen.set(String(p),v);return v;
  }
  add(P,0).ways=1;
  for(const v of queue){
    if(v.d===49)break;
    for(const q of next(v.p)){
      if(distance(q,Z)===0||!real(q))continue;
      const w=seen.get(String(q))??add(q,v.d+1);
      if(w.d===v.d+1){
        w.back.push(v);w.ways+=v.ways;
      }
    }
  }
  const q=seen.get(String(Q));
  assert.deepEqual([q.d,q.ways],[49,307200]);
  const layers=[[q]];
  for(let i=0;i<49;i++){
    const back=layers[0].flatMap(v=>v.back);
    layers.unshift([...new Set(back)].sort((a,b)=>a.p[0]-b.p[0]||a.p[1]-b.p[1]));
  }
  assert.equal(layers.flat().length,73);
  const pts=layers.map(row=>row.map(v=>v.p));
  assert.deepEqual(pts.slice(29,31),[[U],[V]]);
  assert(Math.max(...pts.flat().map(p=>p[0]))===497);
  return pts;
}
export const layers=detour();
export const arcs=layers.slice(1).flatMap((row,i)=>row.flatMap(q=>
  layers[i].filter(p=>distance(p,q)<=40).map(p=>[p,q])));
export function road(name){
  const pts=ref(name+'.json').path.map(({a,b})=>[a,b-Y]);
  const thin=name==='narrow';
  assert.equal(pts.length,thin?8427:8416);
  assert.equal(Math.max(...pts.map(p=>p[0])),thin?450:510);
  if(thin)assert.deepEqual(pts.slice(2686,2689),[P,Z,Q]);
  return pts;
}
