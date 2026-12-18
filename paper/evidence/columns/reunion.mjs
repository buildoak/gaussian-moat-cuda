// Shortest A–B walks before and after erasing Z. Heights omit 60,010,000.
import assert from 'node:assert/strict';
import {real,road,Z,Q,U,V} from './lines.mjs';

const A=[444,405], B=[442,533], D=[455,478];
const order=(p,q)=>p[0]-q[0]||p[1]-q[1];
const near=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2<=40;
const steps=[];
for(let x=-6;x<=6;x++)for(let t=-6;t<=6;t++)if((x||t)&&x*x+t*t<=40)steps.push([x,t]);

function layers(erase){
  const seen=new Set([String(A)]);
  if(erase)seen.add(String(Z));
  const rows=[[A]];
  while(!seen.has(String(B))){
    const next=[];
    for(const [x,t] of rows.at(-1))for(const [i,k] of steps){
      const p=[x+i,t+k], key=String(p);
      if(seen.has(key))continue;
      seen.add(key);
      if(real(p))next.push(p);
    }
    assert(next.length && rows.length<=42);
    rows.push(next);
  }
  // Keep precisely the sites that can reach B in the remaining jumps.
  rows[rows.length-1]=[B];
  for(let k=rows.length-2;k>=0;k--)
    rows[k]=rows[k].filter(p=>rows[k+1].some(q=>near(p,q))).sort(order);
  return rows;
}

// This function also runs in the browser, given just the two arrays of layers.
export function experiment(data){
  const near=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2<=40;
  const {old:before,now:after}=data, extra=after.length-before.length;
  // Each next site accounts for a consecutive block of old walks.
  const count=new Map([[before.at(-1)[0],1]]);
  for(let k=before.length-2;k>=0;k--)for(const p of before[k]){
    let n=0;
    for(const q of before[k+1])if(near(p,q))n+=count.get(q);
    count.set(p,n);
  }
  // Keep the lexicographically first repaired prefix to each reachable site.
  const first=[new Map([[String(after[0][0]),[after[0][0]]]])];
  for(const row of after.slice(1)){
    const next=new Map();
    for(const path of first.at(-1).values())for(const p of row)
      if(near(path.at(-1),p)&&!next.has(String(p)))next.set(String(p),[...path,p]);
    first.push(next);
  }
  // An old site at step k must be reachable at k + extra to keep its suffix.
  const repair=new Map();
  before.forEach((row,k)=>{
    for(const p of row){
      const prefix=first[k+extra].get(String(p));
      if(prefix)repair.set(p,prefix);
    }
  });
  function get(i){
    if(!Number.isInteger(i)||i<1||i>count.get(before[0][0]))throw new RangeError('Unknown walk');
    const old=[before[0][0]], options=[];
    for(let k=1;k<before.length;k++){
      for(const p of before[k])if(near(old[k-1],p)){
        if(i<=count.get(p)){old.push(p);break;}
        i-=count.get(p);
      }
      if(repair.has(old[k]))options.push(k);
    }
    const j=options[0], prefix=repair.get(old[j]);
    const now=[...prefix.slice(0,-1),...old.slice(j)];
    return {old,now,j,options};
  }
  return {get};
}

export const data={old:layers(false),now:layers(true),sample:1,examples:[401,385,2,1]};

// Count from A, independently of the suffix counts in the reader.
function check(rows,jumps,sites,total){
  assert.equal(rows.length,jumps+1);
  assert.equal(rows.flat().length,sites);
  assert(rows.flat().every(real));
  const ways=new Map([[A,1]]);
  for(let k=1;k<=jumps;k++)for(const p of rows[k]){
    let n=0;
    for(const q of rows[k-1])if(near(p,q))n+=ways.get(q);
    assert(n>0);
    ways.set(p,n);
  }
  assert.equal(ways.get(B),total);
}
check(data.old,34,73,77568);
check(data.now,42,58,3200);
assert.deepEqual([data.old[15],data.old[16],data.now[16],data.now[17],data.now[30]],
  [[Z],[Q],[U],[V],[D]]);
assert(!data.now.flat().some(p=>order(p,Z)===0));
assert.equal(new Set([...data.old.flat(),...data.now.flat()].map(String)).size,115);

const {get}=experiment(data);
assert.deepEqual(get(data.sample).old,road('two').slice(2666,2701));
assert.deepEqual(data.examples.map(i=>get(i).j),[22,23,33,34]);

// Check all choices in order. Only the preceding walk has to stay in memory.
const freq={};
let prev;
for(let i=1;i<=77568;i++){
  const {old,now,j,options}=get(i);
  assert(old.length===35&&now.length===43&&j===options[0]);
  if(prev){
    const k=old.findIndex((p,k)=>order(prev[k],p)!==0);
    assert(k>0&&order(prev[k],old[k])<0);
  }
  prev=old;
  for(const [walk,rows] of [[old,data.old],[now,data.now]])walk.forEach((p,k)=>{
    assert(rows[k].some(q=>order(p,q)===0));
    if(k)assert(near(walk[k-1],p));
  });
  for(let k=1;k<=34;k++){
    const possible=data.now[k+8].some(p=>order(old[k],p)===0);
    assert(possible===options.includes(k));
    if(k>=j)assert(order(old[k],now[k+8])===0);
  }
  freq[j]=(freq[j]??0)+1;
}
assert.deepEqual(freq,{22:768,23:3072,33:36864,34:36864});
