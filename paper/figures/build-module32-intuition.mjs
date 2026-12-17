// One real tile, shown at identical scale through the overview stages.
import fs from 'node:fs';
import assert from 'node:assert/strict';
const K=36,S=24,C=6,a0=2400,b0=1000008,Rin=1000008,Rout=1000200;
const prime=n=>{if(n<2)return false;if(n%2===0)return n===2;for(let q=3;q*q<=n;q+=2)if(n%q===0)return false;return true;};
const d2=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
const norm=p=>p[0]**2+p[1]**2,key=p=>p.join(',');
const ps=[];
for(let b=b0-C;b<=b0+S+C;b++)for(let a=a0-C;a<=a0+S+C;a++){
  const n=a*a+b*b;
  if(a>=0&&a<=b&&n>=Rin*Rin&&n<=Rout*Rout&&prime(n))ps.push([a,b]);
}
const order=(p,q)=>p[1]-q[1]||p[0]-q[0],forest=[];
function components(points,cmp=order,save=false){
  const seen=new Set(),out=[];
  for(let i=0;i<points.length;i++)if(!seen.has(i)){
    const queue=[i];seen.add(i);
    for(const j of queue)for(let k=0;k<points.length;k++)if(!seen.has(k)&&d2(points[j],points[k])<=K){
      seen.add(k);queue.push(k);if(save)forest.push([points[j],points[k]]);
    }
    out.push(queue.map(j=>points[j]).sort(cmp));
  }
  return out.sort((a,b)=>cmp(a[0],b[0]));
}
const groups=components(ps,order,true),labels=new Map();
groups.forEach((g,i)=>g.forEach(p=>labels.set(key(p),i+1)));
const parent=ps.map((_,i)=>i),root=i=>{while(parent[i]!==i)i=parent[i];return i;};
for(let i=0;i<ps.length;i++)for(let j=i+1;j<ps.length;j++)if(d2(ps[i],ps[j])<=K)parent[root(j)]=root(i);
for(let i=0;i<ps.length;i++)for(let j=0;j<ps.length;j++)assert.equal(root(i)===root(j),labels.get(key(ps[i]))===labels.get(key(ps[j])));
const faces=['bottom','top','left','right'];
const inFace=(p,f)=>Math.abs(f==='bottom'?p[1]-b0:f==='top'?p[1]-b0-S:f==='left'?p[0]-a0:p[0]-a0-S)<=C;
const ports={},report={};
for(const f of faces){
  ports[f]=components(ps.filter(p=>inFace(p,f)),f==='left'||f==='right'?order:(p,q)=>p[0]-q[0]||p[1]-q[1]);
  report[f]=ports[f].map(g=>{
    const label=labels.get(key(g[0]));assert(g.every(p=>labels.get(key(p))===label));return label;
  });
}
const inner=p=>norm(p)<=(Rin+Math.sqrt(K))**2,outer=p=>norm(p)>=(Rout-Math.sqrt(K))**2;
const im=groups.flatMap((g,i)=>g.some(inner)?[i+1]:[]),om=groups.flatMap((g,i)=>g.some(outer)?[i+1]:[]);
assert.equal(ps.length,50);assert.deepEqual(groups.map(g=>g.length),[49,1]);
assert.deepEqual(report,{bottom:[1,2,1],top:[1],left:[1,1],right:[1,1]});
assert.deepEqual(im,[1,2]);assert.deepEqual(om,[]);
assert(forest.every(([p,q])=>d2(p,q)<=K));assert.equal(forest.length,48);
// Find a real route linking distinct bottom-strip ports through the halo.
const target=new Set(ports.bottom[2].map(key)),queue=[ports.bottom[0][0]],prev=new Map([[key(queue[0]),null]]);
let end;
for(const p of queue){
  if(target.has(key(p))){end=p;break;}
  for(const q of ps)if(!prev.has(key(q))&&d2(p,q)<=K){prev.set(key(q),p);queue.push(q);}
}
assert(end);
const route=[];for(let p=end;p!==null;p=prev.get(key(p)))route.push(p);route.reverse();
assert(route.some(p=>!inFace(p,'bottom')));assert(route.slice(1).every((p,i)=>d2(p,route[i])<=K));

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
const z=5.75,side=(S+2*C)*z,top=56;
const hue=p=>labels.get(key(p))===1?blue:red;
function graph(left,stage){
  const xy=([a,b])=>[left+(a-a0+C)*z,top+(b0+S+C-b)*z];
  const boundary=r=>Array.from({length:S+2*C+1},(_,i)=>[a0-C+i,Math.sqrt(r*r-(a0-C+i)**2)]);
  const lo=boundary(Rin),hi=boundary(Rin+Math.sqrt(K));
  function shade(poly,color){
    body+=`<polygon points="${poly.map(p=>xy(p).join(',')).join(' ')}" fill="${color}"/>`;
  }
  if(stage===2)rect(left,top+S*z,side,2*C*z,'#E1ECFB',blue,1.5);
  if(stage===3)shade([...lo,...hi.reverse()],'#BCE4D8');
  shade([...lo,[a0+S+C,b0-C],[a0-C,b0-C]],'url(#hatch)');
  body+=`<polyline points="${lo.map(p=>xy(p).join(',')).join(' ')}" fill="none" stroke="${gray}"/>`;
  rect(left,top,side,side,'none',gray,1.6,dashed);
  rect(left+C*z,top+C*z,S*z,S*z,'none',ink,1.7);
  if(stage===2){
    for(const [p,q] of forest)line(...xy(p),...xy(q),'#8DAAC6',1.6);
    body+=`<polyline points="${route.map(p=>xy(p).join(',')).join(' ')}" fill="none" stroke="${blue}" stroke-width="3.5"/>`;
  }
  for(const p of ps){
    const [x,y]=xy(p);
    if(stage!==1&&labels.get(key(p))===2)rect(x-4,y-4,8,8,red);
    else dot(x,y,3.15,stage===1?ink:hue(p));
  }
  if(stage===2){
    ports.bottom.forEach((g,i)=>{
      const [x,y]=xy(g[0]),label=left+[22,98,174][i];
      dot(x,y,6.5,'none',hue(g[0]),1.8);
      line(x,y+7,label,top+side+9,gray,1.3);
      text(label,top+side+30,['P₁','P₂','P₃'][i],20,hue(g[0]),'middle',700);
    });
  }
  if(stage===3)for(const g of groups)dot(...xy(g.find(inner)),7,'none',teal,2.5);
}
body+='<defs><pattern id="hatch" width="7" height="7" patternUnits="userSpaceOnUse"><path d="M0 7L7 0" stroke="#A7B9C1" stroke-width="1.2"/></pattern></defs>';
for(const [i,name] of ['1   Find primes','2   Groups and ports','3   Mark groups','4   Report'].entries()){
  const x=14+i*240;
  title(x+side/2,28,name);
  if(i<3)graph(x,i+1);
}
text(117,295,'50 Gaussian primes',19,ink,'middle');
text(597,295,'Both groups meet I',19,teal,'middle',700);
text(738,73,'Face',19,gray,'start',700);
text(921,73,'Labels',19,gray,'end',700);
line(738,84,921,84,rule);
for(const [i,f] of faces.entries()){
  const y=110+i*30;
  text(738,y,f,19);
  text(921,y,'[ '+report[f].join(', ')+' ]',20,ink,'end',i===0?700:400);
}
line(738,215,921,215,rule);
text(738,242,'I',20,teal,'start',700);
text(921,242,'Groups 1, 2',19,ink,'end');
text(738,270,'O',20,blue,'start',700);
text(921,270,'None',19,ink,'end');
line(14,314,924,314,rule);
rect(22,333,20,20,'white',ink,1.8);text(53,350,'Tile proper',19);
rect(176,333,20,20,'white',gray,1.7,dashed);text(206,350,'Halo',19);
dot(298,343,5,blue);text(311,350,'Group 1 (49)',19);
rect(454,338,10,10,red);text(474,350,'Group 2 (1)',19);
dot(609,343,8,'none',teal,2.5);text(626,350,'Example inner-collar prime',19);
save('module32-intuition.svg',366,'From one halo to a compact report','One checked S24 tile at K36. The bottom strip has three ports. A path leaves the strip and connects the first and third ports. Both halo groups meet the inner collar. Hatching excludes points outside the annulus.');
console.log(JSON.stringify({figure:'module32-intuition',K,S,tile:[a0,b0],radii:[Rin,Rout],primes:ps.length,groups:groups.map(g=>g.length),report,inner:im,outer:om,route,checks:'trial-division primes; all-pairs BFS/UF partition equality; face-port containment/order; collar marks; forest and highlighted route edges'}));
