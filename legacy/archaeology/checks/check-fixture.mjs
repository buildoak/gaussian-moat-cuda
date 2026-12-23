import assert from 'node:assert/strict';
import fs from 'node:fs';
const fixture = JSON.parse(fs.readFileSync(new URL('./fixture.json', import.meta.url), 'utf8'));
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

// Text input includes every report and BFS-derived expected projection.
const integers=[fixture.columns.length];
fixture.columns.forEach((column,i)=>{
  integers.push(column.length);
  for(const t of column){
    integers.push(t.j);
    for(const face of t.faces)integers.push(face.length,...face);
    integers.push(t.inner.length,...t.inner,t.outer.length,...t.outer);
  }
  integers.push(Number(states[i].spanning),states[i].frontier.length,...states[i].frontier.flat());
});
assert.equal(integers.join(' ')+'\n', fs.readFileSync(new URL('./fixture.txt', import.meta.url),'utf8'));
console.log('PASS', states.map(s=>[s.frontier.length,s.spanning]));
