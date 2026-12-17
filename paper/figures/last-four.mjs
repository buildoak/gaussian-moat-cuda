// An exhaustive check of the small neighbourhood at the end of the K=40 walk.
// All geometry is relative to T. All norm arithmetic is done with BigInt.
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';

export const tip=[599595644,609775515];
export const letters={A:[-7,-7],B:[-4,-4],C:[-1,-5],T:[0,0],P:[-13,-9],Q:[4,-10]};
export const four='ABCT'.split('');
export const sq=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
const norm=([x,y])=>BigInt(tip[0]+x)**2n+BigInt(tip[1]+y)**2n;
const read=name=>fs.readFileSync(new URL('../../verification/direct-walk/'+name,import.meta.url),'utf8');

// Strong tests for the six positive cases only, well below the first
// simultaneous pseudoprime to all twelve bases (Sorenson and Webster).
export function passes(n){
  assert(37n < n && n < 2n**64n && n%2n === 1n);
  let odd=n-1n, e=0;
  while(odd%2n===0n){odd/=2n;e++;}
  return [2,3,5,7,11,13,17,19,23,29,31,37].every(base=>{
    let p=BigInt(base), x=1n;
    for(let k=odd;k>0n;k/=2n){
      if(k%2n) x=x*p%n;
      p=p*p%n;
    }
    if(x===1n)return true;
    for(let i=0;i<e;i++){
      if(x===n-1n)return true;
      x=x*x%n;
    }
    return false;
  });
}

// The paper's 274 sites come from exit.csv. These 49 extra divisors and
// the prime Q let a reader increase the squared jump all the way to 50.
const extra=[
  [-14,-8,5766053],[-14,-7,2],[-14,-6,3],[-13,-10,2],[-13,-4,2],[-12,-12,42491717],
  [-12,-11,2],[-12,-3,2],[-12,-2,17],[-11,-12,2],[-11,-2,2],[-10,-13,2],[-10,-1,2],
  [-9,0,2],[-9,1,50497],[-8,-14,17],[-8,1,2],[-7,-14,2],[-7,2,2],[-6,-14,5],[-6,3,2],
  [-5,4,2],[-5,5,113],[-4,-13,2],[-4,5,2],[-3,-12,2],[-3,6,2],[-2,-12,3],[-1,-12,2],
  [-1,7,997],[0,-12,5],[0,7,2],[1,7,13],[2,-11,2],[3,-10,2],[3,6,2],[4,-9,2],[4,5,2],
  [5,-8,2],[5,4,2],[5,5,2593],[6,-6,17],[6,-5,2],[6,-4,13],[6,-3,2],[6,3,2],
  [7,-1,6421],[7,0,2],[7,1,13]
];

export function verify(csv=read('exit.csv'),walk=read('k40.json')){
  const lines=csv.trimEnd().split('\n');
  assert.equal(lines.shift(),'dx,dy,label,divisor');
  assert.equal(lines.length,274);
  const sites=new Map();
  for(const line of lines){
    assert(/^-?\d+,-?\d+,(?:[ABCTP],|,\d+)$/.test(line),'bad CSV row');
    const [x,y,name,d]=line.split(',');
    sites.set([+x,+y].join(),{name,d});
  }
  assert.equal(sites.size,274,'duplicate site');
  const result=[];
  const append=new Map(extra.map(([x,y,d])=>[[x,y].join(),{name:'',d:String(d)}]));
  append.set(letters.Q.join(),{name:'Q',d:''});
  const labels=[];
  // All other lattice points are more than seven units away in
  // at least one coordinate. Include the centres themselves.
  for(let y=-14;y<=7;y++)for(let x=-14;x<=7;x++){
    const v=[x,y], min=Math.min(...four.map(c=>sq(v,letters[c])));
    if(min>50)continue;
    const source=min<=40?sites:append;
    const record=source.get(v.join());
    assert(record,'missing site at '+v);
    source.delete(v.join());
    const {d,name}=record;
    const n=norm(v);
    if(name){
      assert.deepEqual(v,letters[name]);
      assert(passes(n));
      labels.push(name);
    }else{
      const f=BigInt(d);
      assert(f>1n && f<n && n%f===0n,'invalid factor at '+v);
    }
    result.push({x,y,name,d,n:String(n),min});
  }
  assert.equal(sites.size+append.size,0,'position outside the union');
  assert.equal(result.length,324);
  assert.equal(result.filter(p=>p.min<=40&&!p.name).length,269);
  assert.equal(labels.sort().join(''),'ABCPQT');
  assert.equal(createHash('sha256').update(walk).digest('hex'),
    'f2df7b2f58088584ad39a6a0cda95a96715081ebd4cf5a31665e2455e0576a92');
  const path=JSON.parse(walk).path;
  assert.equal(path.length,162856);
  const suffix=path.slice(-4).map(({a,b})=>[a-tip[0],b-tip[1]]);
  assert.deepEqual(suffix,[letters.P,letters.A,letters.B,letters.T]);
  assert.equal(path.filter(({a,b})=>a===tip[0]-1&&b===tip[1]-5).length,0);
  // For every limit, test each of the four possible departure sites.
  const links=[];
  for(const a of four)for(const b of labels){
    if(a===b || (four.includes(b)&&a>b))continue;
    const k=sq(letters[a],letters[b]);
    if(k<=50)links.push([a+b,k]);
  }
  assert.deepEqual(links.sort(),[['AB',18],['AC',40],['AP',40],['BC',10],
                                ['BT',32],['CQ',50],['CT',26]]);
  return {sites:result, links,tip};
}
