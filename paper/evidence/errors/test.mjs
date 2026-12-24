import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {runInNewContext} from 'node:vm';
import {search} from './graph.mjs';
import {closeup, overview} from './drawing.mjs';

execFileSync(process.execPath,[fileURLToPath(new URL('build.mjs',import.meta.url)),'--check']);
const key = p => p.x+','+p.y;
const keys = items => new Set(Array.from(items,key));
const jump = (a,b) => [a,b].sort().join('/');

// Separate implementation. Sieve ordinary primes, enumerate radial rows,
// take the twelve possible offsets directly, then repeatedly close the set.
function reference(R,edited) {
  const p = Array(R*R+1).fill(true);
  p[0] = p[1] = false;
  for (let i=2; i<=R; i++) if (p[i])
    for (let j=i*i; j<=R*R; j+=i) p[j] = false;
  const sites = new Set(), starts = new Set(), finishes = new Set();
  for (let y=0; y<=R; y++) for (let x=0; x<=y; x++) {
    const n = x*x + y*y, k = [x,y].join();
    if (n<1225 || n>R*R || !(x===0 ? p[y] && y%4===3 : p[n])) continue;
    sites.add(k);
    if (n<=1369) starts.add(k);
    if (n>=(R-2)**2) finishes.add(k);
  }
  if (R===48 && edited) sites.add('19,42');
  const edges = new Set();
  const offsets = [[1,0],[0,1],[2,0],[0,2],[1,1],[1,-1]];
  for (const a of sites) {
    const [x,y] = a.split(',').map(Number);
    for (const [dx,dy] of offsets) for (const sign of [-1,1]) {
      const b = [x+sign*dx,y+sign*dy].join();
      if (sites.has(b)) edges.add(jump(a,b));
    }
  }
  if (R===47 && edited) assert(edges.delete(jump('17,40','17,42')));
  const reached = new Set(starts);
  for (;;) {
    const n = reached.size;
    for (const edge of edges) {
      const [a,b] = edge.split('/');
      if (reached.has(a) || reached.has(b)) {reached.add(a); reached.add(b);}
    }
    if (reached.size === n) break;
  }
  return {sites,edges,starts,finishes,reached};
}

const cases = [
  [47,false,63,50,12,34,['17,42'],'Across.'],
  [47,true, 63,49,12,33,[],       'A fake moat.'],
  [48,false,71,59,14,34,[],       'A moat.'],
  [48,true, 72,62,14,37,['19,44'],'A fake crossing.']
];
for (const [R,edited,n,m,f,r,last] of cases) {
  const g = search(R,edited), ref = reference(R,edited);
  assert.deepEqual([g.sites.length,g.edges.length,g.starts.length,g.finishes.length,g.reached.size],
    [n,m,9,f,r]);
  assert.deepEqual(g.arrived.map(key),last);
  for (const part of ['sites','starts','finishes','reached']) assert.deepEqual(keys(g[part]),ref[part]);
  assert.deepEqual(new Set(g.edges.map(([a,b])=>jump(key(a),key(b)))),ref.edges);
  for (const p of g.sites) {
    for (const q of p.adj) assert(q.adj.includes(p) && ref.edges.has(jump(key(p),key(q))));
  }
  const route = ['15,32','15,34','16,35','18,35','18,37','17,38','17,40','17,42'];
  if (R===47 && edited) route.pop();
  if (R===48 && edited) {
    route.push('19,42','19,44');
    const extra = g.sites.find(p=>p.extra);
    assert(extra.finish && g.reached.has(extra));
    assert.deepEqual(keys(extra.adj),new Set(['17,42','19,44','20,41']));
    assert.equal([...g.reached].filter(p=>!p.extra).length,36);
  }
  assert(ref.starts.has(route[0]));
  for (let i=1; i<route.length; i++) assert(ref.edges.has(jump(route[i-1],route[i])));
  console.log(R,edited?'edited':'real',n,'dots',m,'jumps',r,'reached',last.length,last.length===1?'real finish':'real finishes');
}
const base = keys(search(48,false).reached);
assert.deepEqual(keys(search(47,false).reached),base);
assert.deepEqual(keys(search(47,true).reached),new Set([...base].filter(p=>p!=='17,42')));
assert.deepEqual(keys(search(48,true).reached),new Set([...base,'19,42','19,44','20,41']));

// Optional direct comparison to the explicit Lean certificates.
if (process.argv[2]) {
  const source = readFileSync(process.argv[2],'utf8');
  for (const part of ['sites','reached']) {
    const list = source.split('def '+part+' : List Point :=')[1].split(']')[0];
    const pairs = [...list.matchAll(/\((\d+),(\d+)\)/g)].map(m=>m[1]+','+m[2]);
    assert.equal(pairs.length,new Set(pairs).size);
    assert.deepEqual(new Set(pairs),keys(search(48,false)[part]));
  }
  console.log('Full sites and reached lists agree with FourCut.lean.');
}

// Execute the actual inline script. No browser or third-party DOM is needed.
const html = readFileSync(new URL('index.html',import.meta.url),'utf8');
assert(!/@@|<script[^>]+src=|<iframe|<image|<link\b/i.test(html));
assert(html.includes("default-src 'none'"));
const code = html.match(/<script>([\s\S]*?)<\/script>/)[1];
class Element {
  listeners = {};
  attributes = {};
  setAttribute(k,v) {this.attributes[k] = v;}
  addEventListener(k,fn) {(this.listeners[k] ??= []).push(fn);}
  fire(k) {for (const f of this.listeners[k]) f();}
  getBoundingClientRect() {return {height:462.25};}
}
for (const mode of ['standalone','observed','fallback']) {
  const elements = new Map();
  for (const [_,id] of html.matchAll(/\bid="([^"]+)"/g)) {
    assert(!elements.has(id));
    elements.set(id,new Element());
  }
  const get = id=>elements.get(id);
  const window = new Element(), body = new Element();
  let messages = 0;
  const parent = mode==='standalone' ? window : {postMessage(m,target) {
    assert.equal(m.type,'moat-errors-height');
    assert.equal(m.height,463);
    assert.equal(target,'*');
    messages++;
  }};
  const context = {window,parent,document:{getElementById:get,body}};
  if (mode==='observed') context.ResizeObserver = class {
    constructor(cb) {this.cb=cb;}
    observe(el) {assert.equal(el,body); this.cb();}
  };
  runInNewContext(code,context,{timeout:3000});
  function check(i) {
    const [R,edited,n,m,f,r,last,answer] = cases[i];
    const g = search(R,edited);
    assert.equal(get('near').attributes['aria-pressed'],String(R===47));
    assert.equal(get('far').attributes['aria-pressed'],String(R===48));
    assert.equal(get('answer').textContent,answer);
    assert.equal(get('dots').textContent,r+' of '+n);
    assert.equal(get('jumps').textContent,String(m));
    assert.equal(get('blue').textContent,last.length+' of '+f);
    assert.equal(get('change').hidden,!edited);
    assert.equal(get('plot').innerHTML,closeup(g));
    assert.equal(get('map').innerHTML,overview(g));
    for (const id of ['action','why','hint','rule']) assert(get(id).textContent.length>0);
  }
  check(0);
  for (const [id,i] of [['edit',1],['near',1],['edit',0],['edit',1],['far',2],
      ['edit',3],['edit',2],['edit',3],['near',0]]) {
    get(id).fire('click');
    check(i);
  }
  if (mode==='fallback') {
    get('more').fire('toggle');
    window.fire('resize');
    assert.equal(messages,12);
  } else assert.equal(messages,mode==='observed'?2:0);
}
console.log('Generated files, four states, both resets and iframe messages checked.');
