// Recreate the five reports and check the two routes at the shared face.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
const S=256,K=36,C=6,rin=73000000,rout=73008192,faces=['bottom','top','left','right'];
const dist=(p,q)=>(p.a-q.a)**2+(p.b-q.b)**2,key=p=>`${p.a},${p.b}`;
const norm=p=>{const n=p.a*p.a+p.b*p.b;assert(Number.isSafeInteger(n));return n;};
const small=[2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79,83,89,97];
function pow(a,d,n){let x=1n;for(;d;d>>=1n,a=a*a%n)if(d&1n)x=x*a%n;return x;}
// Standard deterministic seven-base MR for n<2^64; BigInt modular products.
function prime(n){if(n<2)return false;for(const p of small)if(n%p===0)return n===p;
 const N=BigInt(n);let d=N-1n,s=0;while(!(d&1n)){d>>=1n;s++;}
 for(const a of [2n,325n,9375n,28178n,450775n,9780504n,1795265022n]){if(a%N===0n)continue;let x=pow(a%N,d,N);if(x===1n||x===N-1n)continue;let ok=false;for(let j=1;j<s;j++){x=x*x%N;if(x===N-1n){ok=true;break;}}if(!ok)return false;}return true;
}
let sitesChecked=0;
function vertices(t){const ps=[];for(let b=t.b-C;b<=t.b+S+C;b++)for(let a=t.a-C;a<=t.a+S+C;a++){
 const p={a,b},n=norm(p);sitesChecked++;if(a<0||b<a||n<rin*rin||n>rout*rout)continue;
 if((a===0?b%4===3&&prime(b):prime(n)))ps.push({...p,n,inner:n<=(rin+6)**2,outer:n>=(rout-6)**2});
 }return ps;}
function hd(p,t,f){const u=p.a-t.a,v=p.b-t.b;return f==='bottom'?[u,v]:f==='top'?[u,v-S]:f==='left'?[v,u]:[v,u-S];}
const on=(p,t,f)=>Math.abs(hd(p,t,f)[1])<=C;
const cmp=(t,f)=>(p,q)=>hd(p,t,f)[0]-hd(q,t,f)[0]||hd(p,t,f)[1]-hd(q,t,f)[1];
function graph(ps){const parent=ps.map((_,i)=>i),find=i=>{while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i];}return i;};
 const edges=[],adj=ps.map(()=>[]),index=new Map(ps.map((p,i)=>[key(p),i]));
 for(let i=0;i<ps.length;i++)for(let dy=-C;dy<=0;dy++)for(let dx=-C;dx<=C;dx++){
  if((dy===0&&dx>=0)||dx*dx+dy*dy>K)continue;const j=index.get(`${ps[i].a+dx},${ps[i].b+dy}`);if(j===undefined)continue;
  edges.push([j,i]);adj[i].push(j);adj[j].push(i);const a=find(i),b=find(j);parent[Math.max(a,b)]=Math.min(a,b);
 }
 const roots=ps.map((_,i)=>find(i)),groups=[];for(let i=0;i<ps.length;i++)if(roots[i]===i)groups.push({root:i,members:[]});
 const gm=new Map(groups.map(g=>[g.root,g]));roots.forEach((r,i)=>gm.get(r).members.push(i));
 return {roots,groups,edges,adj};
}
// Independent all-pairs adjacency + BFS, also checks edge-set completeness.
function independent(ps){const adj=ps.map(()=>[]),edges=[];for(let i=0;i<ps.length;i++)for(let j=i+1;j<ps.length;j++)if(dist(ps[i],ps[j])<=K){adj[i].push(j);adj[j].push(i);edges.push([i,j]);}
 const seen=new Set(),roots=[],forest=[];for(let i=0;i<ps.length;i++)if(!seen.has(i)){const q=[i];seen.add(i);roots[i]=i;for(const j of q)for(const k of adj[j])if(!seen.has(k)){seen.add(k);roots[k]=i;q.push(k);forest.push([j,k]);}}
 return {roots,edges,forest};}
function tile(t,verify=false){const ps=vertices(t),g=graph(ps),ports={},wire=new Map();
 for(const group of g.groups){group.inner=group.members.some(i=>ps[i].inner);group.outer=group.members.some(i=>ps[i].outer);
  group.visible=group.inner||group.outer||group.members.some(i=>faces.some(f=>on(ps[i],t,f)));if(group.visible)wire.set(group.root,wire.size+1);group.label=wire.get(group.root)||0;}
 const index=new Map(ps.map((p,i)=>[key(p),i]));
 for(const f of faces){const sp=ps.filter(p=>on(p,t,f)),sg=graph(sp);ports[f]=sg.groups.map(c=>c.members.map(i=>sp[i]).sort(cmp(t,f))).sort((a,b)=>cmp(t,f)(a[0],b[0])).map((c,i)=>({ordinal:i+1,representative:key(c[0]),h:hd(c[0],t,f)[0],d:hd(c[0],t,f)[1],members:c.map(p=>index.get(key(p))),root:g.roots[index.get(key(c[0]))],label:wire.get(g.roots[index.get(key(c[0]))])}));
  if(verify){const ind=independent(sp);assert.deepEqual(sg.roots,ind.roots);}
 }
 const bytes=Buffer.alloc(256);faces.forEach((f,i)=>bytes[i]=ports[f].length);const labels=faces.flatMap(f=>ports[f].map(p=>p.label));assert(wire.size<=128);assert(labels.length<=192);labels.forEach((v,i)=>bytes[4+i]=v);
 for(const group of g.groups)if(group.label){const k=group.label-1;for(const [flag,base] of [['inner',196],['outer',212]])if(group[flag])bytes[base+(k>>3)]|=1<<(k&7);}
 if(!ps.length)bytes[228]=2;
 if(verify){const ind=independent(ps);assert.deepEqual(g.roots,ind.roots);assert.deepEqual(g.edges.map(e=>e.join(',')).sort(),ind.edges.map(e=>e.join(',')).sort());g.forest=ind.forest;
  // K36 gives integer collar thresholds, separately checked via canonical squared test.
  for(const p of ps){const n=BigInt(p.n),ri=BigInt(rin),ro=BigInt(rout);assert.equal(p.inner,(n-ri*ri-36n)**2n<=4n*ri*ri*36n);assert.equal(p.outer,(ro*ro-n+36n)**2n<=4n*ro*ro*36n);}
 }
 return {t,ps,...g,ports,wireCount:wire.size,bytes,labels};}
function examples(t,u,f='right',uf='left'){const pairs=[];for(let i=0;i<t.ports[f].length;i++)for(let j=i+1;j<t.ports[f].length;j++){
 const a=t.ports[f][i],b=t.ports[f][j],c=u.ports[uf][i],d=u.ports[uf][j];pairs.push({i,j,sameT:a.label===b.label,sameU:c.label===d.label,span:Math.abs(a.h-b.h)});}return pairs;}
const candidates=[];let chosen;
for(let i=0;i<8;i++){
 const a=19999744+S*i,b=Math.ceil(Math.sqrt(rin*rin-a*a)/S)*S;
 const t=tile({a,b}),u=tile({a:a+S,b}),pairs=examples(t,u);
 const tj=pairs.filter(p=>p.sameT&&!p.sameU).sort((a,b)=>a.span-b.span),uj=pairs.filter(p=>!p.sameT&&p.sameU).sort((a,b)=>a.span-b.span);
 const row={candidate:i,origin:{a,b},primes:t.ps.length,groups:t.groups.length,retained:t.wireCount,portCounts:faces.map(f=>t.ports[f].length),innerPrimes:t.ps.filter(p=>p.inner).length,joinInT:tj.length,joinInU:uj.length};candidates.push(row);console.log(JSON.stringify(row));
 if(!chosen&&tj.length&&uj.length)chosen={t:t.t,tj:tj[0],uj:uj[0],candidate:i};
}
assert(chosen,'No fixture satisfies the declared visual selection rule.');
const T=tile(chosen.t,true),neighbours={};
for(const [f,of,da,db] of [['bottom','top',0,-S],['top','bottom',0,S],['left','right',-S,0],['right','left',S,0]]){
 const u=tile({a:T.t.a+da,b:T.t.b+db},true);neighbours[f]=u;
 const sets=(t,f)=>t.ports[f].map(p=>p.members.map(i=>key(t.ps[i])).sort());assert.deepEqual(sets(T,f),sets(u,of));
}
const U=neighbours.right;
const pairs=examples(T,U),joinT=pairs.find(p=>p.i===chosen.tj.i&&p.j===chosen.tj.j),joinU=pairs.find(p=>p.i===chosen.uj.i&&p.j===chosen.uj.j);
const selected=[...new Set([joinT.i,joinT.j,joinU.i,joinU.j])].sort((a,b)=>a-b);
function route(t,port1,port2){const targets=new Set(port2.members),prev=new Map(port1.members.map(i=>[i,null])),queue=[...port1.members];let end;for(const i of queue){if(targets.has(i)){end=i;break;}for(const j of t.adj[i])if(!prev.has(j)){prev.set(j,i);queue.push(j);}}assert(end!==undefined);const p=[];for(let i=end;i!==null;i=prev.get(i))p.push(i);return p.reverse();}
const routeT=route(T,T.ports.right[joinT.i],T.ports.right[joinT.j]),routeU=route(U,U.ports.left[joinU.i],U.ports.left[joinU.j]);
assert(routeT.some(i=>!on(T.ps[i],T.t,'right')));assert(routeU.some(i=>!on(U.ps[i],U.t,'left')));
// Direct graph check of the two-halo consequence drawn in the mapping figure.
const combinedPrimes=[...new Map([...T.ps,...U.ps].map(p=>[key(p),p])).values()].sort((p,q)=>p.b-q.b||p.a-q.a);
const combined=graph(combinedPrimes),combinedIndex=new Map(combinedPrimes.map((p,i)=>[key(p),i]));
assert.equal(new Set(selected.map(i=>combined.roots[combinedIndex.get(T.ports.right[i].representative)])).size,1);
assert.deepEqual(selected.map(i=>i+1), [5,6,7]);
for (const t of [T,...Object.values(neighbours)]) {
  const rows=t.ps.map(p=>[p.a,p.b,+p.inner,+p.outer].join(' '));
  rows.push('HEX '+t.bytes.toString('hex'));
  const digest=createHash('sha256').update(rows.join('\n')+'\n').digest('hex');
  console.log(digest, t.t.a, t.t.b, rin, rout);
}
console.log('PASS', {sitesChecked, primes:T.ps.length, groups:T.groups.length, retained:T.wireCount,
  joinsLeft:[joinT.i+1,joinT.j+1], joinsRight:[joinU.i+1,joinU.j+1]});
