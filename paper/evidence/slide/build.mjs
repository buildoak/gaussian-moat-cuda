import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import {slide} from './model.mjs';
import {panels} from './picture.mjs';

const here=file=>new URL(file,import.meta.url);
const read=file=>readFileSync(here(file),'utf8');
const eq=assert.deepEqual;
const norm=([x,y])=>x*x+y*y;
const distance=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
const hits=(ps,t)=>ps.some(p=>norm(p)<=1369) && ps.some(p=>norm(p)>=t);
const letters=vm.runInNewContext(read('../letters/model.js')+'\n({survey,mail,sweep,openColumn})');
const ports={
  A:[[25,28]], B:[[23,30],[23,32]], C:[[26,31],[27,32]],
  D:[[24,35],[26,35]], E:[[23,38],[25,38]]
};
const toJson=a=>JSON.parse(JSON.stringify(a));
const overlap=ports.C.flatMap(p=>ports.D.map(q=>distance(p,q)));
eq(Math.min(...overlap),10);
function inspect(zone,idx,up){
  // Use the other experiment's bitmap ordering, labels and mask layout.
  // Its input indices are measured in units of a five-unit square.
  const j=6+up/5;
  eq([5*j,5*(j+1)],[30+up,35+up]);
  const t=letters.survey(idx,j,35,48);
  const name=up?'BCDE':'ABCD';
  eq(toJson(t.points).map(p=>[p.x,p.y]),zone.halo);
  eq(zone.entries.map(e=>e.name).join(''),name);
  eq(zone.strip.length,up?8:7);
  eq(zone.entries.map(e=>e.label),idx===4?(up?[1,3,2,5]:[1,2,4,3]):(up?[1,3,5,6]:[1,2,4,6]));
  const face=idx===4?3:2;
  const first=4+Array.from(t.letter.slice(0,face)).reduce((a,b)=>a+b,0);
  eq(t.letter[face],4);
  for(const [k,u] of zone.entries.entries()){
    eq(u.points,ports[u.name]);
    eq(toJson(t.faces[face][k]).map(p=>[p.x,p.y]),u.points);
    eq(t.letter[first+k],u.label);
    eq(u.i,idx===4&&u.name==='D');
    eq(u.o,idx===5&&u.name==='C');
    eq((t.letter[196]>>(u.label-1))&1,+u.i);
    eq((t.letter[212]>>(u.label-1))&1,+u.o);
  }
  return t;
}
function open(t,u){
  // The deliberately ignorant reader receives the same row index, so
  // it pairs by position. Only the *metadata* was changed here.
  const top=[{i:0,j:0,letter:t.letter},{i:1,j:0,letter:u.letter}];
  let a={i:-1,right:new Map(),marks:[],yes:false};
  for(const v of top)a=letters.openColumn(a,[v]);
  return a.yes;
}
for(const l of [0,1])for(const r of [0,1])for(const match of [false,true]){
  const z=slide(l,r,match);
  eq(z.dots.length,71);
  eq(z.dots.filter(p=>norm(p)<=1369).length,9);
  eq(z.ends.filter(ps=>ps.some(p=>norm(p)<=1369)).flat().length,34);
  eq(z.ends.some(ps=>hits(ps,2116)),false);
  eq([z.local,z.all],[false,false]);
  eq(z.inferred,!!(l&&!r&&!match));
  eq(z.pairs.length,match&&l!==r?3:4);
  eq(z.pairs.filter(p=>p.same).length,l===r?4:match?3:0);
  const west=inspect(z.left,4,l),east=inspect(z.right,5,r);
  if(!match)eq(open(west,east),z.inferred);
  for(const [walk,farm] of [[z.pathI,z.left],[z.pathO,z.right]]){
    for(const [i,p] of walk.entries()){
      assert(farm.halo.some(q=>distance(q,p)===0));
      if(i)assert([2,4].includes(distance(p,walk[i-1])));
    }
  }
  assert(norm(z.pathI[0])<=1369&&norm(z.pathO.at(-1))>=2116);
  const plot=panels(z);
  for(const s of [plot.grid,plot.table,plot.both])assert(!/undefined|NaN|Infinity/.test(s));
}
const still=panels(slide()).both;
eq(read('../../figures/slide.svg').trim(),still);
const source=['model','picture'].map(k=>read(k+'.mjs').replace(/^export /gm,'')).join('\n');
const html=read('page.html').replace('/*MODEL*/',()=>source).replace('<!--STILL-->',()=>still);
if(process.argv.includes('--check'))eq(html,read('index.html'));
else writeFileSync(here('index.html'),html);
console.log('Four placements, two matching rules. Only the raised left tile and a positional join give a false crossing.');
