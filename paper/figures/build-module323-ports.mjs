// §3.2.3: checked prime-data figures; no CUDA execution or campaign claim.
// Run: node paper/figures/build-module323-ports.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';
const K=36,S=24,C=6,rin=1000008,rout=1000200;
const T={a:2400,b:1000008},U={a:2400,b:999984};
const key=p=>`${p.a},${p.b}`,dist=(p,q)=>(p.a-q.a)**2+(p.b-q.b)**2;
const norm=p=>p.a*p.a+p.b*p.b,rowOrder=(p,q)=>p.b-q.b||p.a-q.a;
const trial=n=>{if(n<2)return false;if(n%2===0)return n===2;for(let d=3;d*d<=n;d+=2)if(n%d===0)return false;return true;};
// Independent divisor oracle; no production implementation is imported.
const sieve=new Uint8Array(1001001),divisors=[];
for(let p=2;p<sieve.length;p++)if(!sieve[p]){divisors.push(p);if(p*p<sieve.length)for(let n=p*p;n<sieve.length;n+=p)sieve[n]=1;}
const oracle=n=>{if(n<2)return false;for(const p of divisors){if(p*p>n)break;if(n%p===0)return n===p;}return true;};
let primalityChecks=0;
function vertices(t){const v=[];for(let b=t.b-C;b<=t.b+S+C;b++)for(let a=t.a-C;a<=t.a+S+C;a++){
  const p={a,b},n=norm(p);assert.equal(trial(n),oracle(n));primalityChecks++;
  if(a>=0&&a<=b&&rin*rin<=n&&n<=rout*rout&&trial(n))v.push(p);
}return v;}
const faces=['bottom','top','left','right'];
function hd(p,t,f){const u=p.a-t.a,v=p.b-t.b;return f==='bottom'?[u,v]:f==='top'?[u,v-S]:f==='left'?[v,u]:[v,u-S];}
const cmp=(t,f)=>(p,q)=>{const a=hd(p,t,f),b=hd(q,t,f);return a[0]-b[0]||a[1]-b[1];};
const strip=(ps,t,f)=>ps.filter(p=>Math.abs(hd(p,t,f)[1])<=C);
const normalize=gs=>gs.map(g=>g.map(key).sort()).sort((a,b)=>a[0].localeCompare(b[0]));
function bfs(ps){const seen=new Set(),groups=[],forest=[];for(let i=0;i<ps.length;i++)if(!seen.has(i)){
  const q=[i];seen.add(i);for(const j of q)for(let k=0;k<ps.length;k++)if(!seen.has(k)&&dist(ps[j],ps[k])<=K){seen.add(k);q.push(k);forest.push([ps[j],ps[k]]);}groups.push(q.map(i=>ps[i]));
}return {groups,forest};}
function uf(ps){const parent=ps.map((_,i)=>i),find=i=>{while(parent[i]!==i){parent[i]=parent[parent[i]];i=parent[i];}return i;};
  for(let i=0;i<ps.length;i++)for(let j=i+1;j<ps.length;j++)if(dist(ps[i],ps[j])<=K){const a=find(i),b=find(j);parent[Math.max(a,b)]=Math.min(a,b);}
  const roots=ps.map((_,i)=>find(i)),m=new Map();roots.forEach((r,i)=>{if(!m.has(r))m.set(r,[]);m.get(r).push(ps[i]);});return {roots,groups:[...m.values()]};
}
const ordered=(gs,t,f)=>gs.map(g=>[...g].sort(cmp(t,f))).sort((a,b)=>cmp(t,f)(a[0],b[0]));
function checkTile(ps,t){const graph=bfs(ps),dsu=uf(ps);assert.deepEqual(normalize(graph.groups),normalize(dsu.groups));
  const index=new Map(ps.map((p,i)=>[key(p),i])),ports={},rootLists={};
  for(const f of faces){const sp=strip(ps,t,f),g=ordered(bfs(sp).groups,t,f);assert.deepEqual(g,ordered(uf([...sp].reverse()).groups,t,f));
    ports[f]=g;rootLists[f]=g.map(c=>{const root=dsu.roots[index.get(key(c[0]))];assert(c.every(p=>dsu.roots[index.get(key(p))]===root));return root;});
  }return {...graph,...dsu,index,ports,rootLists};
}
const tp=vertices(T),up=vertices(U),tg=checkTile(tp,T),ug=checkTile(up,U);
const ports=tg.ports.bottom,shared=strip(tp,T,'bottom');
assert.equal(tp.length,50);assert.equal(up.length,12);
assert.deepEqual(tg.groups.map(g=>g.length),[49,1]);assert.deepEqual(ports.map(g=>g.length),[5,1,6]);
assert.deepEqual(ports,ug.ports.top);assert.deepEqual(shared,up);
assert.deepEqual(ports.map(g=>[g[0].a,g[0].b]),[[2398,1000007],[2411,1000010],[2417,1000012]]);
assert.deepEqual(tg.rootLists.bottom,[0,5,0]);assert.deepEqual(ug.rootLists.top,[0,5,2]);
const dense=g=>{const roots=[...new Set(g.roots)],map=new Map(roots.map((r,i)=>[r,i+1]));return rs=>rs.map(r=>map.get(r));};
assert.deepEqual(dense(tg)(tg.rootLists.bottom),[1,2,1]);assert.deepEqual(dense(ug)(ug.rootLists.top),[1,3,2]);
// All four neighbours independently regenerate their own clipped halos.
let adjacencyChecks=0;
for(const [da,db,f,g] of [[0,-S,'bottom','top'],[0,S,'top','bottom'],[-S,0,'left','right'],[S,0,'right','left']]){
  const t={a:T.a+da,b:T.b+db},v=vertices(t),vp=checkTile(v,t).ports[g];assert.deepEqual(tg.ports[f],vp);
  for(const p of strip(tp,T,f))assert.deepEqual(hd(p,T,f),hd(p,t,g));adjacencyChecks++;
}
// Independent absolute geometry versus CUDA packed-coordinate predicates.
let geometryChecks=0;
for(const k of [36,40])for(const s of [24,256]){const c=Math.floor(Math.sqrt(k)),h=s+2*c+1;
  for(let y=0;y<h;y++)for(let x=0;x<h;x++)for(const f of faces){
    const a=T.a-c+x,b=T.b-c+y,abs=f==='bottom'?Math.abs(b-T.b)<=c:f==='top'?Math.abs(b-T.b-s)<=c:f==='left'?Math.abs(a-T.a)<=c:Math.abs(a-T.a-s)<=c;
    const packed=y*h+x,row=Math.floor(packed/h)-c,col=packed%h-c;
    const d=f==='bottom'?row:f==='top'?row-s:f==='left'?col:col-s;
    assert.equal(abs,-c<=d&&d<=c);geometryChecks++;
  }
}
// Reference sorting versus the source's power-of-two bitonic network.
function bitonic(reps){const a=[...reps],n=2**Math.ceil(Math.log2(Math.max(1,a.length))),less=(p,q)=>p.h<q.h||(p.h===q.h&&(p.d<q.d||(p.d===q.d&&p.label<q.label)));
  while(a.length<n)a.push({h:32767,d:32767,label:255});
  for(let size=2;size<=n;size*=2)for(let stride=size/2;stride;stride/=2)for(let i=0;i<n;i++){const j=i^stride;if(j>i&&((i&size)===0?less(a[j],a[i]):less(a[i],a[j])))[a[i],a[j]]=[a[j],a[i]];}
  return a.slice(0,reps.length);
}
let sortingChecks=0;
for(const [t,g] of [[T,tg],[U,ug]])for(const f of faces){const reps=g.ports[f].map((p,i)=>({h:hd(p[0],t,f)[0],d:hd(p[0],t,f)[1],label:i+1}));assert.deepEqual(bitonic([...reps].reverse()),reps);sortingChecks++;}
for(const n of [0,1,2,3,7,31,32,33,127,128,192]){const a=Array.from({length:n},(_,i)=>({h:i%17,d:Math.floor(i/17),label:i%128+1})).reverse(),expected=[...a].sort((a,b)=>a.h-b.h||a.d-b.d||a.label-b.label);assert.deepEqual(bitonic(a),expected);sortingChecks++;}
// Find and check a route joining P1 to P3 by leaving the shared strip.
const endKeys=new Set(ports[2].map(key)),queue=[ports[0][0]],prev=new Map([[key(queue[0]),null]]);let end;
for(const p of queue){if(endKeys.has(key(p))){end=p;break;}for(const q of tp)if(!prev.has(key(q))&&dist(p,q)<=K){prev.set(key(q),p);queue.push(q);}}
assert(end);const route=[];for(let p=end;p;p=prev.get(key(p)))route.push(p);route.reverse();assert(route.some(p=>Math.abs(hd(p,T,'bottom')[1])>C));assert(route.slice(1).every((p,i)=>dist(p,route[i])<=K));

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

// Both plots use the same h,d coordinates and equal horizontal and vertical scales.
const colors=[blue,red,teal];
const portOf=new Map(ports.flatMap((group,i)=>group.map(p=>[key(p),i])));
const width=S+2*C;
function stripView(left,mid,z,overview){
  const x=h=>left+(C+h)*z,y=d=>mid-d*z;
  const project=p=>[x(p.a-T.a),y(p.b-T.b)];
  const bottom=overview?-C-S:-C;
  let plot=rect(left,y(C),width*z,2*C*z,'#E5EFF9');
  // Sample the inner arc at every integer a, then cover the excluded side.
  const arc=Array.from({length:width+1},(_,k)=>{
    const a=T.a-C+k;
    return project({a,b:Math.sqrt(rin*rin-a*a)});
  });
  plot+=`<polygon points="${[...arc,[x(S+C),y(bottom)],[left,y(bottom)]].join(' ')}" fill="url(#hatch)"/>\n`;
  if(overview){
    for(const d of [0,S]){
      plot+=rect(left,y(d+C),width*z,width*z,'none',grey,1.7,'stroke-dasharray="6 5"');
      plot+=rect(x(0),y(d),S*z,S*z,'none',ink,2.4);
    }
    plot+=center(x(12),y(14)+8,'T',26,ink,700)+center(x(12),y(-14)+8,'U',26,ink,700);
  }else{
    plot+=rect(left,y(C),width*z,2*C*z,'none',grey,1.4);
    for(const h of [-6,0,6,12,18,24,30]){
      if(h>-C&&h<S+C)plot+=line(x(h),y(C),x(h),y(-C),'#BFCFD9',1);
      plot+=center(x(h),y(-C)+24,h<0?'−6':h,18);
    }
    plot+=text(x(30)+27,y(-C)+24,'h',20,ink,'middle',700);
    plot+=text(left-24,y(6)-22,'d',20,ink,'middle',700);
    for(const d of [6,0,-6])plot+=text(left-12,y(d)+6,d<0?'−6':d,18,ink,'end');
    plot+=line(left,mid,x(30),mid,grey,1.4,'stroke-dasharray="5 5"')+line(x(0),mid,x(S),mid,ink,2.3);
    for(const [p,q] of bfs(shared).forest)plot+=line(...project(p),...project(q),colors[portOf.get(key(p))],3);
    for(const [i,h] of [1,11,23].entries())plot+=center(x(h),y(C)-18,'P'+(i+1),21,colors[i],700);
  }
  for(const p of shared){
    const i=portOf.get(key(p)),color=colors[i];
    if(!overview&&ports[i][0]===p)plot+=dot(...project(p),11,'white',color,2.5);
    plot+=dot(...project(p),overview?3.2:5.8,color,'white',1);
  }
  return plot;
}
let art=head(10,28,'Adjacent tiles')+head(296,28,'Order by h, then d');
art+=text(916,28,'h = a − 2400      ·      d = b − 1 000 008',19,ink,'end');
art+=stripView(12,255,6.5,true)+stripView(306,183,16.5,false);
art+=line(270,10,270,476);
const cols=[330,519,731,870];
['Port','First prime (a, b)','(h, d)','Primes'].forEach((s,i)=>art+=center(cols[i],345,s,19,ink,700));
art+=line(296,356,920,356,grey);
ports.forEach((g,i)=>{
  const p=g[0],y=384+36*i;
  const values=['P'+(i+1),`(${p.a}, ${p.b.toLocaleString('en-US').replaceAll(',',' ')})`,`(${hd(p,T,'bottom').join(', ').replaceAll('-','−')})`,g.length];
  values.forEach((v,k)=>art+=center(cols[k],y,v,20,k?ink:colors[i],k?400:700));
  art+=line(296,y+11,920,y+11);
});
art+=center(129,480,'S = 24   ·   C = 6',19);
save('module323-order','The shared strip and its three ordered ports',
  'The dashed halos overlap across the full width, including the corners. The common face is solid. Rings mark the minimum coordinate pair of each port. Hatching excludes points below the annulus.',494,art);
console.log({primalityChecks,adjacencyChecks,geometryChecks,sortingChecks,ports:ports.map(g=>g.length)});
