// Run with node verify.mjs path/to/formal/TileOp
import fs from 'node:fs';
import assert from 'node:assert/strict';
import {fileURLToPath} from 'node:url';
import path from 'node:path';
const lean=process.argv[2]&&path.resolve(process.argv[2]);
process.chdir(fileURLToPath(new URL('.',import.meta.url)));
const source=fs.readFileSync('model.js','utf8');
assert(fs.readFileSync('index.html','utf8').includes(source));
const {model,sites}=Function(source+';return {model,sites}')();
// An independent sieve and lattice-offset search. The queue for the
// origin is unrestricted by radius and visits all eight octants.
const sieve=new Uint8Array(10001).fill(1);
sieve[0]=sieve[1]=0;
for(let k=2;k*k<=10000;k++)if(sieve[k])for(let j=k*k;j<=10000;j+=k)sieve[j]=0;
function isPrime(a,b){
 const n=a*a+b*b;assert(n<10001);
 if(a*b===0){const t=Math.abs(a+b);return t%4===3&&sieve[t]}
 return Boolean(sieve[n]);
}
const step=[[0,1],[1,0],[0,-1],[-1,0],[1,1],[1,-1],[-1,1],[-1,-1],[0,2],[2,0],[0,-2],[-2,0]];
const census=(lo,hi)=>{
 const out=[];
 for(let x=0;x<=hi;x++)for(let y=x;y<=hi;y++){
   const z=x*x+y*y;
   if(z>=lo*lo&&z<=hi*hi&&isPrime(x,y))out.push([x,y]);
 }
 return out;
};
const inside=([x,y])=>0<=x&&x<=y;
const eq=(a,b)=>assert.deepEqual(a.map(String).sort(),b.map(String).sort());
eq(sites,census(0,58));
const fixed=Array.from({length:12},(_,i)=>[-1,false,i+35]);
const presets=[0,1,2].flatMap(i=>[[i,false],[i,true]]);
for(const [i,origin,start] of [...presets,...fixed]){
 const m=model(i,origin,start);
 const ring=census(m.lo,m.hi),inner=census(m.lo,m.lo+2),outer=census(m.hi-2,m.hi);
 eq(m.ring,ring);eq(m.inner,inner);eq(m.outer,outer);
 const eligible=new Set(ring.map(String)),queue=origin?[[0,0]]:inner.slice(), levels=new Map(queue.map(p=>[String(p),0]));
 for(let k=0;k<queue.length;k++){
   const [a,b]=queue[k];
   for(const [da,db] of step){
     const p=[a+da,b+db],id=String(p);
     if(levels.has(id))continue;
     if(origin?!isPrime(...p):!eligible.has(id))continue;
     levels.set(id,levels.get(String(queue[k]))+1);
     queue.push(p);
   }
 }
 eq(m.all,queue.filter(inside));
 for(const [p,l] of m.depth)assert.equal(l,levels.get(String(p)));
 for(const [p,neighbors] of m.neighbors){
   const allowed=new Set(m.graph.map(String));
   eq(neighbors,step.map(([a,b])=>[p[0]+a,p[1]+b]).filter(q=>allowed.has(String(q))));
 }
 assert(m.seeds.includes(m.route[0]));
 m.route.slice(1).forEach((p,j)=>assert(m.neighbors.get(m.route[j]).includes(p)));
 if(i===-1){
   assert.equal(m.hi-m.lo,12);
   assert.equal(m.lo,start);
   const goals=outer.map(p=>levels.get(String(p))).filter(x=>x!==undefined);
   assert.equal(goals.length>0,start===35||start>=43);
   assert.equal(Boolean(m.end),goals.length>0);
   if(goals.length){
     assert.equal(m.route.length-1,Math.min(...goals));
     assert(m.outer.includes(m.route.at(-1)));
   }else{
     const n=p=>p[0]**2+p[1]**2;
     assert.equal(n(m.route.at(-1)),Math.max(...queue.map(n)));
   }
 }else{
   assert.equal(m.end!=null,origin?i===0:i!==1);
   assert.deepEqual(m.far,origin||i!==2?[17,42]:[20,53]);
   assert.equal(m.route.at(-1),m.far);
 }
 console.log(m.lo,m.hi,origin?'origin':'inner',ring.length,inner.length,outer.length,m.all.length,'wave sizes',m.waves.map(w=>w.length).join(','));
}
eq(model(1,false).all,model(0,false).all);
if(lean){
 const read=name=>fs.readFileSync(path.join(lean,name+'.lean'),'utf8');
 const coords=(f,marker)=>[...read(f).split(marker)[1].split(']')[0].matchAll(/\((\d+),\s*(\d+)\)/g)].map(([,a,b])=>[+a,+b]);
 eq(model(0,true).all.slice(1),coords('Four','def sites : List Point :='));
 eq(model(1,false).ring,coords('FourCut','def sites : List Point :='));
 eq(model(1,false).all,coords('FourCut','def reached : List Point :='));
 assert.deepEqual(model(0,false).route,coords('FourCut','def route : List Point :='));
 assert.deepEqual(model(2,false).route,coords('Four','shell.Witness ['));
 console.log('Exact match to 3 Lean point sets and both ordered routes.');
}
