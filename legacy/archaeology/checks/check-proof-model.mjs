// Bounded mathematical falsification checks, independent of production imports.
// Run from any directory: node check-proof-model.mjs [--output=/absolute/path.json]
import assert from 'node:assert/strict';
import fs from 'node:fs';
const counts={sectionCases:0,sections:0,towers:0,diagonalPairs:0,graphCases:0,vertices:0,edges:0,reportNodes:0,sharedPorts:0,representedPairChecks:0,portlessComponents:0,frontierProjections:0,foldPairs:0,radialTests:0};
const isqrt=n=>{let r=Math.floor(Math.sqrt(n));while((r+1)*(r+1)<=n)r++;while(r*r>n)r--;return r;};
const csqrt=n=>{const r=isqrt(n);return r*r===n?r:r+1;};
const pkey=p=>p.join(',');
const norm=p=>p[0]*p[0]+p[1]*p[1];
const dist=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
const prime=n=>{if(n<2)return false;for(let d=2;d*d<=n;d++)if(n%d===0)return false;return true;};
const gp=([a,b])=>a===0?prime(b)&&b%4===3:prime(a*a+b*b);
const fold=([a,b])=>[Math.min(Math.abs(a),Math.abs(b)),Math.max(Math.abs(a),Math.abs(b))];
class UF{constructor(n=0){this.p=Array.from({length:n},(_,i)=>i);this.bits=Array(n).fill(0);}add(bits=0){const i=this.p.length;this.p.push(i);this.bits.push(bits);return i;}find(i){while(this.p[i]!==i){this.p[i]=this.p[this.p[i]];i=this.p[i];}return i;}join(a,b){a=this.find(a);b=this.find(b);if(a!==b){this.p[b]=a;this.bits[a]|=this.bits[b];}}}
const lattice=(ri,ro)=>{const p=[];for(let a=0;2*a*a<=ro*ro;a++)for(let b=a;b<=ro;b++)if(a*a+b*b>=ri*ri&&a*a+b*b<=ro*ro)p.push([a,b]);return p;};
const owners=(v,S)=>{const f=Math.floor(v/S);return v>0&&v%S===0?[f-1,f]:[f];};
const activeFromPoints=(pts,S)=>{const m=new Map;for(const p of pts)for(const i of owners(p[0],S))for(const j of owners(p[1],S))m.set(`${i},${j}`,{i,j});return [...m.values()].sort((a,b)=>a.i-b.i||a.j-b.j);};
// Sections and endpoint-shift lemma: integer sqrt is corrected by exact products.
for(const S of [3,4,5,8,16,31,256])for(const K of [1,2,4,9,36,40]){
 const C=isqrt(K);if(2*C>=S)continue;
 for(const ri of [1,2,3,7,15,31,100,257,1000])for(const extra of [0,1,2]){
  const ro=ri+Math.floor(S*Math.SQRT2+2*Math.sqrt(K))+1+extra,X=isqrt(Math.floor(ro*ro/2));
  const sections=[];let prev;
  for(let a=0;a<=X;a++){
   const L=Math.max(a,csqrt(Math.max(0,ri*ri-a*a))),U=isqrt(ro*ro-a*a);
   assert(L<=U);assert(a*a+L*L>=ri*ri&&a*a+U*U<=ro*ro&&L>=a);
   if(prev){assert(Math.abs(L-prev[0])<=1);assert(Math.abs(U-prev[1])<=1);}
   sections.push([L,U]);prev=[L,U];counts.sections++;
  }
  const towers=[];
  for(let i=0;i*S<=X;i++){
   const sec=sections.slice(i*S,Math.min((i+1)*S,X)+1);
   const m=Math.min(...sec.map(x=>x[0])),M=Math.max(...sec.map(x=>x[1]));
   const low=Math.max(0,Math.ceil(m/S)-1),high=Math.floor(M/S);
   for(let j=low;j<=high;j++)assert(sec.some(([L,U])=>Math.max(L,j*S)<=Math.min(U,(j+1)*S)));
   // Necessary screens + exact endpoint trimming must agree with extrema route.
   let lo=Math.max(0,i-1,Math.ceil((csqrt(Math.max(0,ri*ri-((i+1)*S)**2))-S)/S));
   let hi=Math.floor(isqrt(ro*ro-(i*S)**2)/S);
   const has=j=>sec.some(([L,U])=>Math.max(L,j*S)<=Math.min(U,(j+1)*S));
   while(hi>=lo&&!has(hi))hi--;while(lo<=hi&&!has(lo))lo++;
   assert.deepEqual([lo,hi],[low,high]);
   if(towers.length){const p=towers.at(-1);assert(Math.max(p[0],low)<=Math.min(p[1],high));assert(Math.abs(p[0]-low)<=1&&Math.abs(p[1]-high)<=1);}
   towers.push([low,high]);counts.towers++;
  }
  for(let i=0;i+1<towers.length;i++)for(let j=towers[i][0];j<=towers[i][1];j++)for(const dj of [-1,1]){
   const has=(i,j)=>j>=towers[i][0]&&j<=towers[i][1];
   if(has(i+1,j+dj)){assert(has(i+1,j)||has(i,j+dj));counts.diagonalPairs++;}
  }
  counts.sectionCases++;
 }
}
// Exhaust every pair of small points, including equal folded images.
for(let a=-8;a<=8;a++)for(let b=-8;b<=8;b++)for(let c=-8;c<=8;c++)for(let e=-8;e<=8;e++){
 const p=[a,b],q=[c,e];assert(norm(fold(p))===norm(p));assert(dist(fold(p),fold(q))<=dist(p,q));counts.foldPairs++;
}
// Radial squared tests compared against sign-aware exact radical inequalities.
for(const K of [1,2,3,4,7,9,36,40,64])for(let R=Math.ceil(Math.sqrt(K));R<=80;R++)for(let n=Math.max(0,(R-Math.ceil(Math.sqrt(K))-2)**2);n<=(R+Math.ceil(Math.sqrt(K))+2)**2;n++){
 const eps=BigInt(n-R*R-K),rhs=4n*BigInt(R*R*K),test=eps*eps<=rhs;
 const inner=n>=R*R&&(eps<=0n||eps*eps<=rhs);
 const outer=n<=R*R&&eps<=0n&&eps*eps<=rhs;
 if(n>=R*R)assert.equal(test,inner);
 if(n<=R*R)assert.equal(test,outer);
 if(test)assert(Math.abs(n-R*R-K)<=2*R*Math.ceil(Math.sqrt(K))+1);
 counts.radialTests++;
}
let seed=0x4a17c0de;const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/2**32;};
// Full geometry -> local BFS partitions -> reports -> materialized UF -> frontier.
// Use Gaussian primes AND arbitrary lattice subsets, since transport is geometric.
for(const [S,K] of [[4,1],[5,2],[8,4],[8,9],[16,36],[16,40]])for(const ri of [1,7,19])for(const kind of ['primes','subset']){
 const C=isqrt(K),d=Math.sqrt(K),ro=ri+Math.floor(S*Math.SQRT2+2*d)+1;
 const pts=lattice(ri,ro),tiles=activeFromPoints(pts,S),P=pts.filter(p=>kind==='primes'?gp(p):rand()<0.11);
 const N=P.length,adj=Array.from({length:N},()=>[]),global=new UF(N);
 const mark=p=>(norm(p)<=(ri+d)**2?1:0)|(norm(p)>=(ro-d)**2?2:0);
 for(let i=0;i<N;i++){global.bits[i]=mark(P[i]);for(let j=0;j<i;j++)if(dist(P[i],P[j])<=K){adj[i].push(j);adj[j].push(i);global.join(i,j);counts.edges++;}}
 // Re-OR after all initialisation, independently of vertex creation order.
 for(let i=0;i<N;i++)global.bits[global.find(i)]|=mark(P[i]);
 const components=ids=>{const allowed=new Set(ids),seen=new Set,groups=[];for(const id of ids)if(!seen.has(id)){const q=[id];seen.add(id);for(let k=0;k<q.length;k++)for(const j of adj[q[k]])if(allowed.has(j)&&!seen.has(j)){seen.add(j);q.push(j);}groups.push(q);}return groups;};
 const models=new Map,report=new UF,allNodes=[];
 for(const T of tiles){
  const a=T.i*S,b=T.j*S;
  const ids=P.flatMap((p,id)=>p[0]>=a-C&&p[0]<=a+S+C&&p[1]>=b-C&&p[1]<=b+S+C?[id]:[]);
  const groups=components(ids),which=new Map;groups.forEach((g,k)=>g.forEach(id=>which.set(id,k)));
  const faces=[p=>Math.abs(p[1]-b)<=C,p=>Math.abs(p[1]-b-S)<=C,p=>Math.abs(p[0]-a)<=C,p=>Math.abs(p[0]-a-S)<=C];
  const ports=faces.map((keep,f)=>components(ids.filter(id=>keep(P[id]))).map(g=>g.sort((x,y)=>f<2?P[x][0]-P[y][0]||P[x][1]-P[y][1]:P[x][1]-P[y][1]||P[x][0]-P[y][0])).sort((g,h)=>f<2?P[g[0]][0]-P[h[0]][0]||P[g[0]][1]-P[h[0]][1]:P[g[0]][1]-P[h[0]][1]||P[g[0]][0]-P[h[0]][0]));
  const represented=new Set(ports.flat().map(g=>which.get(g[0]))),nodes=new Map;
  for(let k=0;k<groups.length;k++){
   const g=groups[k],bits=g.reduce((m,id)=>m|mark(P[id]),0);
   if(represented.has(k)){const id=report.add(bits);nodes.set(k,id);allNodes.push({id,prime:g[0],bits,tile:T});}
   else{counts.portlessComponents++;assert.notEqual(bits,3);for(const id of g){assert(P[id][0]>=a&&P[id][0]<=a+S&&P[id][1]>=b&&P[id][1]<=b+S);assert(adj[id].every(x=>g.includes(x)));}}
  }
  const lists=ports.map(ps=>ps.map(g=>nodes.get(which.get(g[0]))));
  models.set(`${T.i},${T.j}`,{...T,ports,lists,nodes:[...nodes.values()]});
 }
 const reportEdges=[];
 for(const T of models.values())for(const [di,dj,f,ff]of [[1,0,3,2],[0,1,1,0]]){
  const U=models.get(`${T.i+di},${T.j+dj}`);if(!U)continue;
  assert.deepEqual(T.ports[f].map(g=>g.slice().sort((a,b)=>a-b)),U.ports[ff].map(g=>g.slice().sort((a,b)=>a-b)));
  T.lists[f].forEach((u,k)=>{const v=U.lists[ff][k];report.join(u,v);reportEdges.push([u,v]);counts.sharedPorts++;});
 }
 for(let a=0;a<allNodes.length;a++)for(let b=0;b<a;b++){
  const x=allNodes[a],y=allNodes[b];assert.equal(report.find(x.id)===report.find(y.id),global.find(x.prime)===global.find(y.prime));counts.representedPairChecks++;
 }
 const both=u=>u.bits.some((_,i)=>u.find(i)===i&&u.bits[i]===3);
 assert.equal(both(report),both(global));
 // Independent streaming state carries a partition map, not production UF data.
 let front=[],classes=[],sticky=false;const prefix=new UF(report.p.length);
 for(const n of allNodes)prefix.bits[n.id]=n.bits;
 const indexOfNode=new Map(allNodes.map(n=>[n.id,n.tile.i]));
 for(let i=0;i<=Math.max(...tiles.map(t=>t.i));i++){
  const current=[...models.values()].filter(t=>t.i===i),currNodes=current.flatMap(t=>t.nodes),small=new UF(classes.length);
  classes.forEach((c,k)=>small.bits[k]=c.bits);
  const mapping=new Map(currNodes.map(n=>[n,small.add(allNodes[n].bits)]));
  const oldMap=new Map(front.map(e=>[e.node,e.cls]));
  for(const [u,v]of reportEdges)if(Math.max(indexOfNode.get(u),indexOfNode.get(v))===i){
   prefix.join(u,v);small.join(mapping.has(u)?mapping.get(u):oldMap.get(u),mapping.has(v)?mapping.get(v):oldMap.get(v));
  }
  sticky ||= both(small);
  const right=current.flatMap(t=>t.lists[3]),roots=new Map;classes=[];front=[];
  for(const node of right){const r=small.find(mapping.get(node));if(!roots.has(r)){roots.set(r,classes.length);classes.push({bits:small.bits[r]});}front.push({node,cls:roots.get(r)});}
  for(const e of front){assert.equal(classes[e.cls].bits,prefix.bits[prefix.find(e.node)]);for(const f of front){assert.equal(e.cls===f.cls,prefix.find(e.node)===prefix.find(f.node));counts.frontierProjections++;}}
  const prefixPositive=allNodes.some(n=>n.tile.i<=i&&prefix.bits[prefix.find(n.id)]===3);assert.equal(sticky,prefixPositive);
 }
 assert.equal(sticky,both(report));
 counts.graphCases++;counts.vertices+=N;counts.reportNodes+=allNodes.length;
}
const result={status:'PASS',counts,seed:'0x4a17c0de',scope:'bounded exact-integer section/geometry, graph/report/frontier, fold and radial model checks; not proof, production execution, GPU or campaign certification'};
const out=process.argv.find(s=>s.startsWith('--output='));if(out)fs.writeFileSync(out.slice(9),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result,null,2));
