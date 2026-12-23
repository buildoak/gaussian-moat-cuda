// Compare the drawing, the checked lists and the actual single-file experiment.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {graph,paths,first,last,key,sq,P,Q,R,A,Y,middle} from './model.mjs';
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8');
const raw=read('data.json');
const {sites,absent,tables}=graph(JSON.parse(raw));
assert.deepEqual(tables.map(({a,b,edges})=>[a.size,b.size,edges.length]),[[52,45,3],[52,18,1],[18,14,2]]);
assert.deepEqual(paths.map(p=>p.length-1),[20,19,21]);
assert.equal(paths[2].findIndex(p=>key(p)===key(R)),13);
assert.equal(absent.get('0,59'),5);
assert.deepEqual([sq(A,middle[0]),sq(...middle),sq(middle[1],Y),sq(A,Y)],[20,34,26,144]);
assert.deepEqual([...tables[0].a.keys(),...tables[0].b.keys()].sort(),[...sites.keys()].sort());
for(const alter of [
  src=>{src.lucas.at(-1)[1]=1;},
  src=>{src.lucas.at(-1)[2].pop();},
  src=>{src.omitted[1][2]=1;},
  src=>{src.primes.shift();},
  src=>{src.omitted.shift();},
  src=>{src.omitted.push(src.omitted[0]);},
  src=>{src.primes[0]=[0,59];}
]){
  const src=JSON.parse(raw);
  alter(src);
  assert.throws(()=>graph(src));
}

// The two full-size surveys in §3.2.3 use 5.5 pixels per unit and a common height.
// Check the first jump in P5, both dark walks and both copies of the route in P6.
const figure=read('../../figures/module323-real-mapping.svg');
const lines=[...figure.matchAll(/<path d="M([\d.]+),([\d.]+) L([\d.]+),([\d.]+)" fill="none" stroke="(#[\dA-F]+)" stroke-width="3(?:\.8)?"/g)];
const poly=vs=>vs.slice(1).map((u,i)=>[vs[i],u]);
const segs=(panel,c)=>lines.filter(m=>(Number(m[1])<376?0:1)===panel&&m[5]===c).map(m=>{
  const to=(x,y)=>[(x-(panel?376:48))/5.5-30,108-(y-65)/5.5];
  return [to(m[1],m[2]),to(m[3],m[4])];
});
for(const panel of [0,1]){
  assert.deepEqual(segs(panel,'#575757'),poly(first.slice(0,2)));
  assert.deepEqual(segs(panel,'#315978'),poly([A,...middle,Y]));
  assert.deepEqual(segs(panel,'#1D1D1D'),poly(panel?last:[...first.slice(1),A]));
}

// The Lean proof requires enclosures. Here check the stronger equality with
// the exact distance lists, using the small, independent collection of norms.
const lean=read('../../../formal/farm/Bridge.lean');
const same=(a,b)=>assert.deepEqual([...a.entries()].sort(),[...b.entries()].sort());
for(const [name,table] of [['A',tables[0].a],['B',tables[1].b],['C',tables[0].b]]){
  const rows=lean.split('private def ball'+name+' :')[1].split('private theorem check'+name)[0];
  const pairs=[...rows.matchAll(/\(atFace \(?(-?\d+)\)? (\d+),(\d+)\)/g)].map(m=>[m[1]+','+m[2],Number(m[3])]);
  assert.equal(pairs.length,table.size);
  same(new Map(pairs),table);
}
assert.deepEqual(tables.map(({p,q,r,s})=>[p,q,r+s+1]),[[P,Q,19],[P,R,13],[R,Q,8]]);

const html=read('index.html');
const ids=new Map();
for(const m of html.matchAll(/ id="(\w+)"/g)){
  assert(!ids.has(m[1]));
  ids.set(m[1],{setAttribute(k,v){this[k]=v;},addEventListener(k,v){this[k]=v;}});
}
const get=id=>ids.get(id);
const code=html.split('<script>')[1].split('</script>')[0];
const state=Function('document',code.replace('\nexperiment(document,','\nreturn experiment(document,'))({getElementById:get});
assert.match(get('status').textContent,/2,609 excluded/);
const options=['one','two','three'];
let frames=0;
for(const proving of [false,true]){
  get(proving?'proof':'walk').click();
  assert.equal(state().proving,proving);
  assert.equal(get(proving?'proof':'walk')['aria-pressed'],'true');
  for(const [i,button] of options.entries()){
    get(button).click();
    assert.equal(get(button)['aria-pressed'],'true');
    assert.equal(options.filter(k=>get(k)['aria-pressed']==='true').length,1);
    assert.equal(state().which,i);
    const {a,b,r,s,edges}=tables[i];
    const max=proving?Math.max(r,s)+1:paths[i].length-1;
    assert.equal(Number(get('step').max),max);
    get('reset').click();
    assert.equal(state().at,proving?max:10);
    get('reset').click();
    assert.equal(state().at,proving?0:max);
    get('step').value='-1';
    get('step').input();
    get('prev').click();
    for(let n=0;n<=max;n++){
      assert.equal(state().at,n);
      assert.equal(Number(get('step').value),n);
      assert.equal(get('prev').disabled,n===0);
      assert.equal(get('next').disabled,n===max);
      const svg=get('chart').innerHTML;
      assert(!/NaN|Infinity|undefined|<script/.test(svg));
      for(const match of svg.matchAll(/\b(?:cx|cy|x|y)="(-?[\d.]+)"/g))assert(Number(match[1])>=0&&Number(match[1])<=480,match[0]);
      if(proving){
        const num=m=>[...m.values()].filter(d=>d<=n).length;
        const expected=num(a)+' from '+['5','5','R'][i]+'  ·  '+num(b)+' from '+['7','R','7'][i]+'  ·  0 in common';
        assert.equal(get('stats').textContent,expected);
        assert.equal((svg.match(/<path [^>]*stroke="#b13805"/g)||[]).length,n===max?edges.length:0);
      }else{
        const current=paths[i][n],delta=sq(paths[i][Math.max(0,n-1)],current);
        assert.ok(get('stats').textContent.endsWith('('+current.join(', ').replaceAll('-','−')+')'));
        if(n)assert.ok(get('detail').textContent.includes('= '+delta+' ≤ 36.'));
      }
      frames++;
      get('next').click();
    }
    assert.equal(state().at,max);
    get('prev').click();
    assert.equal(state().at,max-1);
    get('step').value='6';
    get('step').input();
    assert.equal(state().at,Math.min(max,6));
  }
}
console.log('PASS',frames,'views, Figure 17, three Lean lists and seven deliberately damaged inputs.');
