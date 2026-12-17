// Schematic report composition, checked by full graph BFS and an independent UF.
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import assert from 'node:assert/strict';

const dir=path.dirname(fileURLToPath(import.meta.url));
const fixture=JSON.parse(fs.readFileSync(path.join(dir,'fixtures','composition.json'),'utf8'));
const tiles=fixture.columns.flatMap((column,i)=>column.map(t=>({...t,i})));
const key=(t,g)=>`${t.name}:${g}`;
const labels=t=>[...new Set(t.faces.flat())];
const bits=(t,g)=>(t.inner.includes(g)?1:0)|(t.outer.includes(g)?2:0);

function graphThrough(last){
  const included=tiles.filter(t=>t.i<=last),adj=new Map(),marks=new Map(),edges=[];
  for(const t of included)for(const g of labels(t)){
    assert(g>=1&&g<=128);adj.set(key(t,g),new Set());marks.set(key(t,g),bits(t,g));
  }
  for(const t of included)for(const [di,dj,f,opposite] of [[1,0,3,2],[0,1,1,0]]){
    const u=included.find(u=>u.i===t.i+di&&u.j===t.j+dj);
    if(!u)continue;
    assert.equal(t.faces[f].length,u.faces[opposite].length);
    t.faces[f].forEach((g,k)=>{
      const a=key(t,g),b=key(u,u.faces[opposite][k]);
      adj.get(a).add(b);adj.get(b).add(a);edges.push({a,b,k:k+1});
    });
  }
  // Oracle 1: full graph traversal; never retires any vertex.
  const seen=new Set(),components=[],which=new Map();
  for(const start of adj.keys())if(!seen.has(start)){
    const q=[start];seen.add(start);let reach=0;
    for(const node of q){
      reach|=marks.get(node);which.set(node,components.length);
      for(const next of adj.get(node))if(!seen.has(next)){seen.add(next);q.push(next);}
    }
    components.push({nodes:q.sort(),reach});
  }
  // Oracle 2: disjoint sets applied to the same explicit identification list.
  const parent=new Map([...adj.keys()].map(k=>[k,k]));
  const find=x=>{while(parent.get(x)!==x)x=parent.get(x);return x;};
  for(const {a,b} of edges)parent.set(find(a),find(b));
  for(const a of adj.keys())for(const b of adj.keys())
    assert.equal(find(a)===find(b),which.get(a)===which.get(b));
  const ufMarks=new Map();
  for(const [node,reach] of marks)ufMarks.set(find(node),(ufMarks.get(find(node))??0)|reach);
  for(const [node,id] of which)assert.equal(ufMarks.get(find(node)),components[id].reach);
  const frontier=[],canonical=new Map();
  for(const t of included.filter(t=>t.i===last).sort((a,b)=>a.j-b.j)){
    t.faces[3].forEach((g,k)=>{
      const id=which.get(key(t,g));
      if(!canonical.has(id))canonical.set(id,canonical.size+1);
      frontier.push([t.j,k+1,canonical.get(id),components[id].reach]);
    });
  }
  return {i:last,components,edges,frontier,spanning:components.some(c=>c.reach===3)};
}
const states=fixture.columns.map((_,i)=>graphThrough(i));
assert.deepEqual(states.map(s=>s.frontier),[
  [[0,1,1,1],[0,2,2,0],[0,3,1,1],[0,4,3,0]],
  [[0,1,1,1],[0,2,1,1]],[]
]);
assert.deepEqual(states.map(s=>s.spanning),[false,false,true]);
assert.deepEqual(states[2].components,[
  {nodes:['A:1','A:2','B:2','B:3','C:1','C:2'],reach:3},
  {nodes:['A:3','B:1'],reach:0}
]);
assert.equal(states[2].edges.length,6);
assert.equal(states[1].components[1].nodes.join(','),'A:3,B:1');

const ink='#172F40', green='#08776B', blue='#285C9D', red='#BC5029', grey='#627684';
const paleGreen='#D9F0EA', paleBlue='#E1ECFB', paleGrey='#EDF2F5', rule='#CAD6DD';
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const text=(x,y,s,size=20,color=ink,anchor='start',weight=400)=>
  `<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${color}" text-anchor="${anchor}">${esc(s)}</text>\n`;
const mid=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const title=(x,y,s,color=ink)=>text(x,y,s,23,color,'start',700);
const line=(x,y,u,v,color=ink,w=2,dash='')=>
  `<path d="M${x} ${y} L${u} ${v}" stroke="${color}" stroke-width="${w}" stroke-dasharray="${dash||'none'}" fill="none"/>\n`;
const rect=(x,y,w,h,fill,stroke='none',sw=2,dash='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" stroke-dasharray="${dash||'none'}"/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=2.5)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
const arrow=(x,y,u)=>line(x,y,u,y)+line(u-9,y-6,u,y)+line(u-9,y+6,u,y);
function write(name,h,label,desc,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${h}" viewBox="0 0 940 ${h}" role="img" aria-labelledby="title desc">
<title id="title">${esc(label)}</title><desc id="desc">${esc(desc)}</desc>
<rect width="940" height="${h}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round" stroke-linecap="round">
${body}</g></svg>\n`;
  fs.writeFileSync(path.join(dir,name+'.svg'),svg);
}

const group=(x,y,name,mark=0)=>{
  const color=[ink,green,blue][mark];
  return dot(x,y,27,['white',paleGreen,paleBlue][mark],color)+mid(x,y+7,name,20,color,700);
};
const port=(x,y,label)=>rect(x-15,y-15,30,30,'white',ink)+mid(x,y+7,label,20);
const [A,B,C]=tiles;
assert.deepEqual(tiles.map(t=>t.faces),[
  [[],[],[],[1,2,1,3]], [[],[],[2,2,3,1],[2,3]], [[],[],[1,2],[]]
]);
assert.deepEqual(tiles.map(t=>[t.inner,t.outer]),[[[1],[]],[[],[]],[[],[1]]]);

// The nested link from A:1 to port 3 passes outside A:2.
let b='';
for (const [l,r,name] of [[12,212,'Tile A'],[305,625,'Tile B'],[718,928,'Tile C']]){
  b+=mid((l+r)/2,27,name,23,ink,700)+line(l,40,r,40,rule);
}
for (const [x,h] of [[182,'Right'],[335,'Left'],[595,'Right'],[748,'Left']]) b+=mid(x,68,h,19);
const points={'A:1':[49,103],'A:2':[112,169],'A:3':[90,301],
              'B:2':[465,136],'B:3':[465,235],'B:1':[465,301],
              'C:1':[851,136],'C:2':[851,235]};
for(const [u,v,x1,x2,ys] of [[A,B,182,335,[103,169,235,301]],[B,C,595,748,[136,235]]]){
  ys.forEach((y,k)=>{
    const g=u.faces[3][k],h=v.faces[2][k];
    const [x0,y0]=points[key(u,g)],[x3,y3]=points[key(v,h)];
    if(u===A && k===2) b+='<path d="M49 103 V202 Q49 235 82 235 H182" fill="none" stroke="'+ink+'" stroke-width="2"/>';
    else b+=line(x0,y0,x1,y);
    b+=line(x2,y,x3,y3)+line(x1,y,x2,y,grey,2.5,'7 6');
    b+=mid((x1+x2)/2,y-10,'k = '+(k+1),18)+port(x1,y,g)+port(x2,y,h);
  });
}
for(const t of tiles)for(const g of labels(t)){
  const id=key(t,g);
  b+=group(...points[id],id,bits(t,g));
}
b+=mid(49,64,'I',21,green,700)+mid(851,96,'O',21,blue,700);
for(const [x,w,label,i,color] of [[12,592,'Crossing with I and O',0,green],[624,304,'No collar marks',1,ink]]){
  b+=rect(x,353,w,78,i?paleGrey:paleGreen)+text(x+17,381,label,21,color,'start',700);
  states[2].components[i].nodes.forEach((node,j)=>b+=text(x+17+94*j,415,node,21));
}
write('module34-composition',443,'Matching ports in three schematic reports',
  'Dashed lines join equal positions. After six matches the component containing A:1 and C:1 has both collar marks. A:3 and B:1 form a separate component.',b);

// Restrict each prefix to the equivalence classes still meeting its right face.
b=title(14,28,'After A')+arrow(144,21,226)+title(265,28,'Join B')+arrow(418,21,550)+title(590,28,'Keep B’s right ports');
for(const x of [239,563])b+=line(x,48,x,348,rule,1.5);
b+=mid(50,69,'Port',19)+mid(151,69,'Class',19);
for(const [,k,id,mark] of states[0].frontier){
  const y=115+60*(k-1);
  b+=port(50,y,k)+mid(142,y+7,'A:'+id,21,mark?green:ink,700);
  if(mark)b+=mid(197,y+7,'I',21,green,700);
}
b+=mid(310,69,'Old class',19)+mid(495,69,'B group',19);
const rows={'A:1':120,'A:2':206,'A:3':295,'B:2':206,'B:3':120,'B:1':295};
for (const edge of states[1].edges) b+=line(310,rows[edge.a],495,rows[edge.b],edge.k===4?red:ink,2.5);
for (const [id,y] of Object.entries(rows))b+=group(id[0]==='A'?310:495,y,id,id==='A:1'?1:0);
b+=mid(403,337,'No right port',19,red,700);
b+=mid(661,69,'(row, port)',19)+mid(843,69,'Class',19);
for(const [j,k,id,mark] of states[1].frontier){
  const y=120+(k-1)*86;
  assert.equal(id,1);assert.equal(mark,1);
  b+=mid(661,y+7,'('+j+', '+k+')',21)+line(709,y,843,163,green,3);
}
b+=dot(843,163,31,paleGreen,green)+mid(843,171,'I',23,green,700);
b+=mid(750,276,'B:2 and B:3 connect',21)+mid(750,305,'through A:1.',21);
b+=line(14,361,926,361,rule)+title(14,395,'After C')+text(140,395,'C:1 adds O. The last component retires.',21);
b+=text(140,429,'Frontier empty',21,ink,'start',700)+text(430,429,'Crossing flag stays true',21,green,'start',700);
write('module34-frontier',443,'Frontier compaction in the three-report example',
  'Four ports of A reference three classes. The first two classes merge and the last retires. The two remaining ports of B retain one inner-marked class. C adds the outer mark before the frontier empties.',b);
console.log('PASS: BFS and union–find agree on all three prefix partitions and marks.');
