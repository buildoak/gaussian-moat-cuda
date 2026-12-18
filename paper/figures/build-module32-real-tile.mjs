// Real S256/K36 tile, independently regenerated near radius 73 million.
// Run from any directory: node paper/figures/build-module32-real-tile.mjs
// No CUDA execution, campaign provenance, or campaign acceptance is claimed.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import assert from 'node:assert/strict';
const dir=path.dirname(fileURLToPath(import.meta.url)),repo=path.resolve(dir,'../..');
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
// A fixed eight-tile scout; first fixture containing both directions of local
// joining across the right interface. Log the selection data for each candidate.
let chosen;
for(let i=0;i<8;i++){
 const a=19999744+S*i,b=Math.ceil(Math.sqrt(rin*rin-a*a)/S)*S;
 const t=tile({a,b}),u=tile({a:a+S,b}),pairs=examples(t,u);
 const tj=pairs.filter(p=>p.sameT&&!p.sameU).sort((a,b)=>a.span-b.span),uj=pairs.filter(p=>!p.sameT&&p.sameU).sort((a,b)=>a.span-b.span);
 const row={candidate:i,origin:{a,b},primes:t.ps.length,groups:t.groups.length,retained:t.wireCount,portCounts:faces.map(f=>t.ports[f].length),innerPrimes:t.ps.filter(p=>p.inner).length,joinInT:tj.length,joinInU:uj.length};console.log(JSON.stringify(row));
 if(!chosen&&tj.length&&uj.length)chosen={t:t.t,tj:tj[0],uj:uj[0],candidate:i};
}
assert(chosen,'No fixture satisfies the declared visual selection rule.');
const T=tile(chosen.t,true),neighbours={};
for(const [f,of,da,db] of [['bottom','top',0,-S],['top','bottom',0,S],['left','right',-S,0],['right','left',S,0]]){
 const u=tile({a:T.t.a+da,b:T.t.b+db},true);neighbours[f]=u;
 const sets=(t,f)=>t.ports[f].map(p=>p.members.map(i=>key(t.ps[i])).sort());assert.deepEqual(sets(T,f),sets(u,of));
}
const U=neighbours.right;
// Compile and call the production C++ reference using independent enumeration
// and FJ64 tests; normalization is explicitly disabled to retain (b,a) order.
const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'real-tile-ref-')),binary=path.join(tmp,'check-reference');
const cpp=path.join(repo,'tiles-maxxing/cpp-campaign-v2');
try {
execFileSync(process.env.CXX || 'c++',['-std=c++17','-O2','-DK_SQ=36','-I'+path.join(cpp,'include'),'-I'+path.join(cpp,'src'),path.join(dir,'fixtures','check-reference.cpp'),...['primality.cpp','tileop.cpp','union_find.cpp'].map(f=>path.join(cpp,'src',f)),'-o',binary],{stdio:'pipe'});
for(const t of [T,...Object.values(neighbours)]){
 const lines=execFileSync(binary,[t.t.a,t.t.b,rin,rout].map(String),{encoding:'utf8'}).trim().split('\n'),hex=lines.pop().slice(4);
 assert.deepEqual(lines.map(s=>s.split(' ').map(Number)),t.ps.map(p=>[p.a,p.b,+p.inner,+p.outer]));assert.equal(hex,t.bytes.toString('hex'));
}
} finally {
  fs.rmSync(tmp,{recursive:true,force:true});
}
const pairs=examples(T,U),joinT=pairs.find(p=>p.i===chosen.tj.i&&p.j===chosen.tj.j),joinU=pairs.find(p=>p.i===chosen.uj.i&&p.j===chosen.uj.j);
const selected=[...new Set([joinT.i,joinT.j,joinU.i,joinU.j])].sort((a,b)=>a-b);
function route(t,port1,port2){const targets=new Set(port2.members),prev=new Map(port1.members.map(i=>[i,null])),queue=[...port1.members];let end;for(const i of queue){if(targets.has(i)){end=i;break;}for(const j of t.adj[i])if(!prev.has(j)){prev.set(j,i);queue.push(j);}}assert(end!==undefined);const p=[];for(let i=end;i!==null;i=prev.get(i))p.push(i);return p.reverse();}
const routeT=route(T,T.ports.right[joinT.i],T.ports.right[joinT.j]),routeU=route(U,U.ports.left[joinU.i],U.ports.left[joinU.j]);
assert(routeT.some(i=>!on(T.ps[i],T.t,'right')));assert(routeU.some(i=>!on(U.ps[i],U.t,'left')));
const summary={status:'INDEPENDENTLY_REGENERATED_ILLUSTRATION_NOT_CUDA_OR_CAMPAIGN_CAPTURE',K,S,C,rin,rout,origin:T.t,haloSites:269**2,primes:T.ps.length,edges:T.edges.length,haloGroups:T.groups.length,retainedGroups:T.wireCount,portCounts:faces.map(f=>T.ports[f].length),totalPorts:T.labels.length,innerPrimes:T.ps.filter(p=>p.inner).length,outerPrimes:T.ps.filter(p=>p.outer).length,innerGroups:T.groups.filter(g=>g.inner).map(g=>g.label),outerGroups:T.groups.filter(g=>g.outer).map(g=>g.label),faceLists:Object.fromEntries(faces.map(f=>[f,T.ports[f].map(p=>p.label)])),selectedPorts:selected.map(i=>({ordinal:i+1,labelT:T.ports.right[i].label,labelU:U.ports.left[i].label,size:T.ports.right[i].members.length,representative:T.ports.right[i].representative})),joinT:[joinT.i+1,joinT.j+1],joinU:[joinU.i+1,joinU.j+1],routeT:routeT.map(i=>key(T.ps[i])),routeU:routeU.map(i=>key(U.ps[i])),checks:{allPairsBfsVersusOffsetUf:'PASS: all five halos and twenty face strips',neighbourOrderedPortEquality:'PASS: all four neighbours',primalityAnd256ByteReference:'PASS: all five halos versus separately enumerated C++ FJ64 and input-order encoder',radialMasks:'PASS: BigInt squared tests versus integer K36 collar thresholds',sitesEnumerated:sitesChecked},reportHex:T.bytes.toString('hex')};

// SVG rendering follows below; every point and line is backed by the data above.
// Direct graph check of the two-halo consequence drawn in the mapping figure.
const combinedPrimes=[...new Map([...T.ps,...U.ps].map(p=>[key(p),p])).values()].sort((p,q)=>p.b-q.b||p.a-q.a);
const combined=graph(combinedPrimes),combinedIndex=new Map(combinedPrimes.map((p,i)=>[key(p),i]));
assert.equal(new Set(selected.map(i=>combined.roots[combinedIndex.get(T.ports.right[i].representative)])).size,1);
summary.checks.composedSelectedPorts='PASS: P5/P6/P7 share a component of the directly generated two-halo graph';
summary.selectedPorts.forEach(p=>{p.rootT=T.ports.right[p.ordinal-1].root;p.rootU=U.ports.left[p.ordinal-1].root;});

const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',grey='#627684',rule='#D8E1E6';
const escapeText=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;');
const text=(x,y,s,size=20,color=ink,align='start',weight=400)=>
  `<text x="${x}" y="${y}" fill="${color}" font-size="${size}" text-anchor="${align}" font-weight="${weight}">${escapeText(s)}</text>\n`;
const head=(x,y,s)=>text(x,y,s,23,ink,'start',700);
const center=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const rect=(x,y,w,h,fill,stroke='none',sw=1,attr='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${attr}/>\n`;
const line=(x,y,u,v,color=rule,sw=1.4,attr='')=>
  `<path d="M${x},${y} L${u},${v}" fill="none" stroke="${color}" stroke-width="${sw}" ${attr}/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=1)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
function save(file,title,desc,height,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img" aria-labelledby="title desc">
<title id="title">${escapeText(title)}</title><desc id="desc">${escapeText(desc)}</desc>
<defs><pattern id="hatch" width="8" height="8" patternUnits="userSpaceOnUse"><path d="M-1 1L1 -1M0 8L8 0M7 9L9 7" stroke="#BBCAD2" stroke-width="1.3"/></pattern></defs>
${rect(0,0,940,height,'white')}<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  assert(!/NaN|undefined|Infinity/.test(svg));
  fs.writeFileSync(new URL(file+'.svg',import.meta.url),svg);
}

assert.deepEqual([summary.primes,summary.edges,summary.haloGroups,summary.retainedGroups,summary.totalPorts],[2506,4850,120,53,75]);
assert.deepEqual(summary.portCounts,[22,21,16,16]);
assert.deepEqual([summary.innerPrimes,summary.outerPrimes],[0,0]);
assert.deepEqual(summary.selectedPorts.map(p=>[p.ordinal,p.size,p.rootT,p.rootU,p.labelT]),[
  [5,5,5,301,5],[6,30,5,174,5],[7,1,746,174,23]
]);
assert.deepEqual([T.t.a,T.t.b],[19999744,70206976]);
console.log(JSON.stringify(summary,null,2));

// Shared-face detail. Both views share the same signed coordinates.
const seam=T.t.a+S,base=T.t.b;
const portColors=[blue,teal,red];
const byKey=new Map();
selected.forEach((i,k)=>T.ports.right[i].members.forEach(j=>byKey.set(key(T.ps[j]),k)));
const local=p=>[p.a-seam,p.b-base];
const onFive=[[-1,38],[-5,40]];
const onSix=[[-6,59],[-4,63],[1,60],[6,59]];
assert.deepEqual([routeT.length,routeU.length],[11,7]);
assert.deepEqual(local(T.ps[routeT[0]]),onFive[1]);
assert.deepEqual(local(T.ps[routeT.at(-1)]),onSix[0]);
assert.deepEqual(local(U.ps[routeU[0]]),onSix.at(-1));
assert.deepEqual(local(U.ps[routeU.at(-1)]),[3,74]);
const zoom=5.5,y0=65,w=54*zoom,height=84*zoom;
function panel(t,f,x0,title,routeIds){
  const isT=t===T;
  const x=d=>x0+(d+30)*zoom,y=h=>y0+(108-h)*zoom;
  const pos=p=>[x(p.a-seam),y(p.b-base)];
  const inCrop=p=>p.a>=seam-30&&p.a<=seam+24&&p.b>=base+24&&p.b<=base+108;
  assert(routeIds.every(i=>inCrop(t.ps[i])));
  let art=head(x0,29,title);
  art+=rect(x0,y0,w,height,'white',grey);
  art+=rect(isT?x(C):x0,y0,(isT?18:24)*zoom,height,'url(#hatch)');
  art+=rect(x(-C),y0,2*C*zoom,height,'#DFEAF3');
  art+=line(x(0),y0,x(0),y(24),grey,1.6,'stroke-dasharray="4 5"');
  for(const [i,j] of t.edges){
    if(inCrop(t.ps[i])&&inCrop(t.ps[j]))art+=line(...pos(t.ps[i]),...pos(t.ps[j]),'#BACAD3',1.2);
  }
  for(const p of t.ps)if(inCrop(p)&&!byKey.has(key(p)))art+=dot(...pos(p),2.5,'#93A7B4');
  for(const [j,i] of routeIds.entries()){
    if(j)art+=line(...pos(t.ps[routeIds[j-1]]),...pos(t.ps[i]),ink,3);
  }
  // The two dark walks end at different members of P6. Give the reader
  // the same three missing jumps in both panels, plus the first jump of P5.
  for(const [k,links] of [onFive,onSix].entries()) {
    const path=links.map(([a,b])=>t.ps.find(p=>p.a===seam+a&&p.b===base+b));
    for(const [i,p] of path.entries()) {
      assert(t.ports[f][selected[k]].members.includes(t.ps.indexOf(p)));
      if(i) {
        assert(dist(path[i-1],p)>0&&dist(path[i-1],p)<=K);
        art+=line(...pos(path[i-1]),...pos(p),'#fff',6.5);
        art+=line(...pos(path[i-1]),...pos(p),portColors[k],3.8);
      }
    }
  }
  for(const i of routeIds)art+=dot(...pos(t.ps[i]),3.6,'white',ink,2);
  selected.forEach((i,k)=>{
    const port=t.ports[f][i],color=portColors[k];
    for(const j of port.members){
      assert(inCrop(t.ps[j]));
      art+=dot(...pos(t.ps[j]),3.9,color,'white',0.7);
    }
    const [u,v]=pos(t.ps[port.members[0]]);
    const lx=isT?x(15):x(-17),sign=isT?1:-1;
    art+=line(u+sign*9,v,lx-sign*21,v,color,1.7);
    art+=dot(u,v,7.5,'none',color,2.3);
    art+=rect(lx-20,v-14,40,28,'white')+center(lx,v+7,'P'+(i+1),20,color,700);
  });
  for(const d of [-30,-6,0,6,24])art+=center(x(d)+(d===-30?8:d===24?-6:0),y(24)+25,d.toString().replace('-','−'),18);
  art+=center(x(0),y(24)+50,'d',19,ink,700);
  if(isT){
    for(const h of [40,60,80,100])art+=text(x0-8,y(h)+6,h,18,ink,'end');
    art+=center(26,y0-1,'h',19,ink,700);
  }
  return art;
}
let mapping=panel(T,'right',48,'T joins P5 and P6',routeT)+panel(U,'left',376,'U joins P6 and P7',routeU);
mapping+=head(716,29,'Local halo roots');
for(const [i,name] of ['Port','T','U'].entries())mapping+=center(742+78*i,85,name,19,ink,700);
mapping+=line(712,101,928,101,grey);
summary.selectedPorts.forEach((p,k)=>{
  const v=140+51*k;
  mapping+=center(742,v,'P'+p.ordinal,21,portColors[k],700);
  mapping+=center(820,v,p.rootT,21,ink,k<2?700:400)+center(898,v,p.rootU,21,ink,k>0?700:400);
  mapping+=line(712,v+15,928,v+15);
});
mapping+=head(716,313,'After joining');
for(const [k,i] of selected.entries()){
  const v=358+78*k;
  if(k<2){
    mapping+=line(749,v,749,v+78,ink,2.5);
    mapping+=text(778,v+45,k===0?'via T':'via U',19);
  }
  mapping+=dot(749,v,23,'white',portColors[k],2.5)+center(749,v+7,'P'+(i+1),20,portColors[k],700);
}
mapping+=text(48,617,'h = b − 70 206 976     ·     d = a − 20 000 000',19);
mapping+=rect(485,600,22,18,'#DFEAF3',grey)+text(518,617,'Shared strip',19);
mapping+=rect(667,600,22,18,'url(#hatch)',grey)+text(700,617,'Outside this halo',19);
save('module323-real-mapping','Matching three ports across two halos',
  'Rings mark port representatives. Start with the blue jump. Follow the dark path on T to P6. Three green jumps inside the shared strip lead to the dark path on U. T joins ports 5 and 6 at root 5. U joins ports 6 and 7 at root 174.',634,mapping);

// Complete graph and the corresponding 75 port labels.
const px=47,py=65,z=2,extent=(S+2*C)*z;
const xy=p=>[px+(p.a-T.t.a+C)*z,py+(T.t.b+S+C-p.b)*z];
const groupsByRoot=new Map(T.groups.map(g=>[g.root,g.label]));
const labels=T.roots.map(root=>groupsByRoot.get(root));
const colors=new Map([[5,blue],[23,red],[25,teal],[38,ink]]);
let tileArt=head(12,28,'2,506 primes and 4,850 permitted jumps')+head(621,28,'Ordered port labels');
for(const face of faces){
  const vertical=['left','right'].includes(face);
  tileArt+=rect(px+(face==='right'?S*z:0),py+(face==='bottom'?S*z:0),
    vertical?2*C*z:extent,vertical?extent:2*C*z,'#E5EDF3');
}
for(const t of [0,64,128,192,256]){
  const [x,y]=xy({a:T.t.a+t,b:T.t.b+t});
  tileArt+=line(x,py,x,py+extent,'#E4EAED',1)+line(px,y,px+extent,y,'#E4EAED',1);
  tileArt+=text(px-9,y+6,t,18,ink,'end')+center(x,py+extent+25,t,18);
}
for(const [i,j] of T.edges){
  const c=colors.get(labels[i]);
  assert.equal(labels[i],labels[j]);
  tileArt+=line(...xy(T.ps[i]),...xy(T.ps[j]),c||'#BCC8D0',c?1.04:0.74);
}
T.ps.forEach((p,i)=>{
  const c=colors.get(labels[i]);
  tileArt+=dot(...xy(p),c?1.65:1.35,c||'#899EAA');
});
tileArt+=rect(px,py,extent,extent,'none',grey,1.5,'stroke-dasharray="6 5"');
tileArt+=rect(px+C*z,py+C*z,S*z,S*z,'none',ink,1.7);
for(const face of faces)for(const p of T.ports[face]){
  tileArt+=dot(...xy(T.ps[p.members[0]]),3.55,'none',colors.get(p.label)||grey,1.15);
}
tileArt+=center(320,662,'Offsets from (19 999 744, 70 206 976)',19);
tileArt+=line(599,6,599,674);
// Label the four highlighted groups directly so they remain identifiable
// in monochrome. Anchor each label to an actual extremal group member.
for(const [label,color] of colors){
  const g=T.groups.find(g=>g.label===label);
  const members=g.members.map(i=>xy(T.ps[i]));
  const axis=label===23?0:1,sign=label===5||label===23?-1:1;
  const [x,y]=members.sort((a,b)=>sign*(a[axis]-b[axis])||a[0]-b[0])[0];
  const cx=label===23?599:x,cy=label===23?y:label===5?622:47;
  tileArt+=line(x,y,cx,cy,color,1.6);
  tileArt+=rect(cx-13,cy-11,26,22,color)+center(cx,cy+7,label,18,'white',700);
}
const xList=625;
faces.forEach((face,k)=>{
  const y=78+k*114,list=T.ports[face];
  tileArt+=text(xList,y,face[0].toUpperCase()+face.slice(1),21,ink,'start',700);
  tileArt+=text(924,y,list.length+' ports',19,ink,'end');
  list.forEach(({label,ordinal},i)=>{
    const x=xList+28*(i%11),top=y+12+33*Math.floor(i/11),color=colors.get(label);
    tileArt+=rect(x,top,27,31,color||'#EDF2F5');
    tileArt+=center(x+13.5,top+22,label,18,color?'white':ink,color?700:400);
    if(face==='right'&&[5,6,7].includes(ordinal))tileArt+=line(x,top+32,x+26,top+32,ink,2);
  });
});
tileArt+=line(620,515,925,515,grey);
tileArt+=text(620,546,'75 of 192 ports',20)+text(620,576,'53 of 128 groups',20);
tileArt+=text(620,606,'Both collar masks are zero',20);
tileArt+=text(620,636,'Status 0x00',20)+text(924,636,'256 bytes',20,ink,'end',700);
tileArt+=line(12,687,925,687);
tileArt+=dot(24,714,6,'white',grey,2)+text(42,720,'Port representative',19);
tileArt+=line(258,714,289,714,ink,2)+text(301,720,'Tile',19);
tileArt+=line(376,714,410,714,grey,2,'stroke-dasharray="6 5"')+text(420,720,'Halo',19);
tileArt+=rect(498,704,22,18,'#E5EDF3',grey)+text(531,720,'Face strip',19);
tileArt+=text(924,720,'CPU reconstruction',19,grey,'end');
save('module32-real-tile','A complete production-size tile and its report',
  'The full 269 by 269 lattice halo contains 120 groups. Colours highlight labels 5, 23, 25 and 38. Face lists continue on a second line after position 11. Underlined positions 5, 6 and 7 on the right face store 5, 5 and 23.',739,tileArt);
