// Shared-strip agreement for the paper's S24/K36 prime fixture.
import fs from 'node:fs';
import assert from 'node:assert/strict';

const K=36,C=6,S=24,a0=24,b0=2072,Rin=2000,Rout=2200;
const prime=n=>{if(n<2)return false;for(let d=2;d*d<=n;d++)if(n%d===0)return false;return true;};
const key=p=>p.join(',');
const d2=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
const cmp=(p,q)=>p[1]-q[1]||p[0]-q[0];
function vertices(x,y){
  const ps=[];
  for(let b=y-C;b<=y+S+C;b++)for(let a=x-C;a<=x+S+C;a++){
    const n=a*a+b*b;
    if(a>=0&&b>=a&&n>=Rin*Rin&&n<=Rout*Rout&&prime(n))ps.push([a,b]);
  }
  return ps;
}
function face(ps,x,y,f){return ps.filter(([a,b])=>Math.abs(f==='right'?a-x-S:f==='left'?a-x:f==='top'?b-y-S:b-y)<=C);}
function groups(ps,order=cmp,uf=false){
  let out=[];
  if(uf){
    const p=ps.map((_,i)=>i),root=i=>{while(p[i]!==i)i=p[i];return i;};
    for(let i=0;i<ps.length;i++)for(let j=i+1;j<ps.length;j++)if(d2(ps[i],ps[j])<=K)p[root(j)]=root(i);
    const m=new Map();ps.forEach((q,i)=>{const r=root(i);if(!m.has(r))m.set(r,[]);m.get(r).push(q);});out=[...m.values()];
  }else{
    const seen=new Set();
    for(let i=0;i<ps.length;i++)if(!seen.has(i)){
      const q=[i];seen.add(i);
      for(let n=0;n<q.length;n++)for(let j=0;j<ps.length;j++)if(!seen.has(j)&&d2(ps[q[n]],ps[j])<=K){seen.add(j);q.push(j);}
      out.push(q.map(j=>ps[j]));
    }
  }
  return out.map(g=>g.sort(order)).sort((p,q)=>order(p[0],q[0]));
}
const ps=vertices(a0,b0),qs=vertices(a0+S,b0);
const strip=face(ps,a0,b0,'right'),other=face(qs,a0+S,b0,'left');
const ports=groups(strip),halo=groups(ps);
assert.deepEqual(strip,other);
assert.deepEqual(ports,groups(other));
assert.deepEqual(ports,groups(strip,cmp,true));
assert.deepEqual(halo,groups(ps,cmp,true));
assert.equal(ps.length,114);assert.equal(halo.length,1);
assert.deepEqual(ports.map(p=>p.length),[22,14]);
// Verify actual implementation order under translated tile-local frames.
const localOrder=(x,y,vertical)=>(p,q)=>{
  const pkey=vertical?[p[1]-y,p[0]-x]:[p[0]-x,p[1]-y];
  const qkey=vertical?[q[1]-y,q[0]-x]:[q[0]-x,q[1]-y];
  return pkey[0]-qkey[0]||pkey[1]-qkey[1];
};
let adjacencyChecks=0;
for(const [dx,dy,f,g] of [[S,0,'right','left'],[-S,0,'left','right'],[0,S,'top','bottom'],[0,-S,'bottom','top']]){
  const nx=a0+dx,ny=b0+dy,fp=face(ps,a0,b0,f),gp=face(vertices(nx,ny),nx,ny,g),vertical=dx!==0;
  assert.deepEqual(fp,gp);
  const p=groups(fp,localOrder(a0,b0,vertical)),q=groups(gp,localOrder(nx,ny,vertical));
  assert.deepEqual(p,q);assert.deepEqual(p,groups(fp,localOrder(a0,b0,vertical),true));adjacencyChecks++;
}
// Independently regenerate primality by sieve over every norm in both shown halos.
const maxNorm=(a0+2*S+C)**2+(b0+S+C)**2,composite=new Uint8Array(maxNorm+1);
composite[0]=composite[1]=1;
for(let p=2;p*p<=maxNorm;p++)if(!composite[p])for(let n=p*p;n<=maxNorm;n+=p)composite[n]=1;
for(const x of [a0,a0+S]){
  const sievePoints=[];
  for(let b=b0-C;b<=b0+S+C;b++)for(let a=x-C;a<=x+S+C;a++)if(!composite[a*a+b*b])sievePoints.push([a,b]);
  assert.deepEqual(vertices(x,b0),sievePoints);
}
const route=[[45,2074],[40,2077],[37,2082],[37,2088],[43,2088]];
const pointSet=new Set(ps.map(key));
assert(route.every(p=>pointSet.has(key(p))));
assert(route.slice(1).every((p,i)=>d2(p,route[i])<=K));
assert(ports[0].some(p=>key(p)===key(route[0]))&&ports[1].some(p=>key(p)===key(route.at(-1))));
assert(route.some(([a])=>a<a0+S-C));

// Reverse input order and use a second algorithm for U, then canonically order it.
const portsU=groups([...other].reverse(),localOrder(a0+S,b0,true),true);
assert.deepEqual(ports,portsU);
function spanningForest(partition){
  const edges=[];
  for(const port of partition){
    const seen=new Set([key(port[0])]),queue=[port[0]];
    for(const p of queue)for(const q of port)if(!seen.has(key(q))&&d2(p,q)<=K){
      seen.add(key(q));queue.push(q);edges.push([p,q]);
    }
    assert.equal(seen.size,port.length);
  }
  assert.equal(edges.length,strip.length-partition.length);
  assert(edges.every(([p,q])=>d2(p,q)<=K));
  return edges;
}
const forests=[spanningForest(ports),spanningForest(portsU)];
// Shared visual conventions, with all coordinates in SVG units.
const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',gray='#627684',pale='#EAF0F3',rule='#C2D0D6';
let body='';
function text(x,y,value,size=20,fill=ink,anchor='start',weight=400){
  const safe=String(value).replaceAll('&','&amp;').replaceAll('<','&lt;');
  body+=`<text x="${x}" y="${y}" font-size="${size}" fill="${fill}" text-anchor="${anchor}" font-weight="${weight}">${safe}</text>\n`;
}
function title(x,y,value,anchor='middle'){text(x,y,value,22,ink,anchor,700);}
function rect(x,y,w,h,fill='none',stroke='none',sw=1,extra=''){
  body+=`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
function dot(x,y,r,fill,stroke='none',sw=1){
  body+=`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
}
function line(x,y,u,v,stroke=gray,sw=1.5,extra=''){
  body+=`<line x1="${x}" y1="${y}" x2="${u}" y2="${v}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
const dashed='stroke-dasharray="6 5"';
function save(file,height,name,description){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img">
<title>${name}</title><desc>${description}</desc>
<rect width="940" height="${height}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  fs.writeFileSync(new URL(file,import.meta.url),svg);
  body='';
}
const z=5.5,top=56,base=top+(S+2*C)*z,ox=14;
const point=([a,b])=>[ox+(a-a0+C)*z,base-(b-b0+C)*z];
title(179,28,'Shared strip');
rect(...point([a0+S-C,b0+S+C]),2*C*z,(S+2*C)*z,'#DBE6ED');
for(const x of [a0,a0+S]){
  rect(...point([x-C,b0+S+C]),(S+2*C)*z,(S+2*C)*z,'none',gray,1.6,dashed);
  rect(...point([x,b0+S]),S*z,S*z,'none',ink,1.8);
}
for(const p of strip)dot(...point(p),2.6,ink);
text(90,163,'T',24,ink,'middle',700);
text(267,163,'U',24,ink,'middle',700);
text(179,287,'6 units on each side of the face',19,ink,'middle');
const colors=[blue,red],names=['P₁','P₂'];
const portColor=new Map(ports.flatMap((g,i)=>g.map(p=>[key(p),colors[i]])));
for(const [j,x] of [392,537].entries()){
  const coords=([a,b])=>[x+(a-(a0+S-C))*z,base-(b-b0+C)*z];
  title(x+C*z,28,j===0?'T right':'U left');
  rect(x,top,2*C*z,(S+2*C)*z,'#F1F5F7',rule);
  for(const [p,q] of forests[j])line(...coords(p),...coords(q),portColor.get(key(p)),1.6);
  for(const [i,g] of (j?portsU:ports).entries()){
    for(const p of g){
      const [u,v]=coords(p);
      if(i===0)dot(u,v,3,blue);
      else rect(u-2.9,v-2.9,5.8,5.8,red);
    }
    dot(...coords(g[0]),6.5,'none',colors[i],2);
    const midY=g.reduce((sum,p)=>sum+coords(p)[1],0)/g.length;
    text(x+80,midY+6,names[i],20,colors[i],'start',700);
  }
}
text(513,287,'Rings mark the first primes',19,ink,'middle');
title(804,28,'Ordered ports');
text(684,81,'Port',18,gray,'start',700);
text(771,81,'Size',18,gray,'middle',700);
text(914,81,'First (b, a)',18,gray,'end',700);
line(683,94,920,94,rule);
ports.forEach((g,i)=>{
  const y=129+i*40;
  text(684,y,names[i],21,colors[i],'start',700);
  text(771,y,g.length,20,ink,'middle');
  text(920,y,`(${g[0][1]}, ${g[0][0]})`,19,ink,'end');
});
line(683,187,920,187,rule);
text(802,220,'Each face stores two',19,ink,'middle');
text(802,247,'local group labels.',19,ink,'middle');
save('module32-shared-port-construction.svg',302,'Two jobs independently construct matching ports','Aligned tiles T and U compute the same ordered strip components using only the 36 strip primes. Each job keeps two entries with its own local halo labels.');
console.log(JSON.stringify({figure:'module32-shared-port-construction',stripPrimes:strip.length,portSizes:ports.map(p=>p.length),forestEdges:forests.map(f=>f.length),checks:'independently generated T/U strips; reversed-input union-find versus traversal; canonical order; checked spanning forests'}));
