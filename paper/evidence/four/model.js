'use strict';
const cases=[[35,47],[35,48],[46,58]];
const examples=[
  [[15,32],[15,34],[16,35],[18,35],[18,37],[17,38],[17,40],[17,42]],
  [[19,44],[19,46],[20,47],[20,49],[20,51],[20,53]]
];
const n2=([x,y])=>x*x+y*y;
const d2=([x,y],[u,v])=>n2([x-u,y-v]);
const point=p=>'('+p.join(', ')+')';
const byRadius=(a,b)=>n2(b)-n2(a);
const prime=n=>{
  if(n<2) return false;
  for(let d=2; d*d<=n; d++) if(n%d===0) return false;
  return true;
};
const zero=[0,0], sites=[];
for(let y=1;y<=58;y++) for(let x=0;x<=y;x++) {
  const p=[x,y];
  if(n2(p)<=58**2 && (x===0? y%4===3 && prime(y):prime(n2(p)))) sites.push(p);
}
const lookup=p=>sites.find(q=>d2(p,q)===0);
function model(which,origin,start){
  const sliding=which===-1;
  if(sliding&&(origin||!Number.isInteger(start)||start<35||start>46))throw new RangeError('Invalid ring');
  const [lo,hi]=sliding?[start,start+12]:cases[which];
  const ring=sites.filter(p=>n2(p)>=lo**2 && n2(p)<=hi**2);
  const inner=ring.filter(p=>n2(p)<=(lo+2)**2);
  const outer=ring.filter(p=>n2(p)>=(hi-2)**2);
  const graph=origin ? [zero,...sites]:ring;
  const seeds=origin ? [zero]:inner;
  const neighbors=new Map(graph.map(p=>[p,graph.filter(q=>q!==p && d2(p,q)<=4).sort(byRadius)]));
  const depth=new Map(seeds.map(p=>[p,0])), parent=new Map();
  const waves=[seeds];
  for(const [p,level] of depth) for(const q of neighbors.get(p)){
    if(depth.has(q)) continue;
    depth.set(q,level+1);
    parent.set(q,p);
    (waves[level+1]??=[]).push(q);
  }
  const all=[...depth.keys()];
  const far=all.slice().sort(byRadius)[0];
  const end=all.find(p=>outer.includes(p));
  function path(p){
    const result=[];
    while(p) {result.push(p); p=parent.get(p);}
    return result.reverse();
  }
  const example=examples[which===2?1:0].map(lookup);
  const route=sliding ? path(end||far) :
    origin ? path(which===2 ? far:example[0]).concat(which===2?[]:example.slice(1)):example;
  return {which,lo,hi,origin,ring,inner,outer,seeds,graph,neighbors,depth,waves,all,far,end,route};
}
