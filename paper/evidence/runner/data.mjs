// The sources of Figures 62 and 63 and the page that lets you follow the walk.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const read=f=>readFileSync(new URL('../../../formal/enclosure/'+f,import.meta.url),'utf8');
export const columns=JSON.parse(read('shape.json'));
export const walk=read('road.csv').trim().split('\n').slice(1).map(l=>l.split(',').map(Number));
export const lone=[39409447,53308602], tip=[39408844,53309591];
export const P=[39436262,53289077], Q=[39436265,53289076];
export const norm=([x,y])=>x*x+y*y;
export const distance=([x,y],[u,v])=>norm([x-u,y-v]);
export const advance=([x,y],a,b)=>[x+a,y+b];

// Only for the positive coordinates in these pictures. All squared norms
// here are safe integers. Use arbitrary precision for modular products.
export function prime(p){
  const n=BigInt(norm(p));
  if(n%2n===0n)return false;
  let d=n-1n,s=0;
  while(d%2n===0n){d>>=1n;s++;}
  for(const a of [2n,3n,5n,7n,11n,13n,17n,19n,23n,29n,31n,37n]){
    let v=1n,f=a;
    for(let t=d;t;t>>=1n){if(t%2n)v=v*f%n;f=f*f%n;}
    if(v===1n||v===n-1n)continue;
    for(let i=1;i<s&&v!==n-1n;i++)v=v*v%n;
    if(v!==n-1n)return false;
  }
  return true;
}
const lookup=new Map(columns.map(row=>[row[0],row]));
export function colour([x,y]){
  const row=lookup.get(x);
  if(row)for(const k of [1,2])if(row[k].some(([a,b])=>a<=y&&y<=b))return k;
  return 0;
}
// Combine adjacent, equal runs before sending them to the typesetter.
// Coordinates of centres in this map are offsets from the northwest
// corner. A square extends half a unit either side of its centre.
const x0=39408838,y0=53311120;
export const west=([x,y])=>[x-x0,y0-y];
export function outline(k){
  const runs=[],last=new Map();
  let total=0;
  for (const row of columns) {
    const x=row[0]-x0;
    if(x>10000)continue;
    for(const [a,b] of row[k]){
      const key=a+','+b,prev=last.get(key);
      total+=b-a+1;
      if(prev&&prev[0]+prev[2]===x)prev[2]++;
      else {
        const r=[x,y0-b,1,b-a+1];
        last.set(key,r);
        runs.push(r);
      }
    }
  }
  assert.equal(total,runs.reduce((s,[,,w,h])=>s+w*h,0));
  return runs.map(([x,y,w,h])=>'M'+x+' '+y+'h'+w+'v'+h+'h-'+w+'Z').join('');
}
assert.equal(walk.length,1427);
assert.deepEqual(walk[0],[39409466,53308589]);
assert.deepEqual(walk[116],[39409739,53308690]);
assert.deepEqual(walk[117],[39409741,53308694]);
assert.deepEqual(walk[1426],[39411816,53311081]);
assert(walk.every((p,i)=>colour(p)===1 && prime(p) &&
  (!i||distance(p,walk[i-1])>0&&distance(p,walk[i-1])<=36)));
assert(walk.every(p=>norm(p)<=norm(walk[1426])));
assert(norm(P)<norm(walk[117])&&norm(walk[117])<norm(Q));
assert(prime(tip)&&prime(lone));
assert.deepEqual(lookup.get(tip[0])[1],[[53309591,53309591]]);
assert.deepEqual(lookup.get(tip[0]-6),[39408838,[],[[53309591,53309591]]]);
assert.equal(norm(advance(tip,-6,0)),5*878993801019505);
assert.deepEqual(lookup.get(tip[0]+1)[1],[[53309588,53309598]]);
assert.deepEqual(lookup.get(tip[0]-4),[39408840,[],[[53309585,53309601]]]);
