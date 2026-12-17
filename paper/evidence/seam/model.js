'use strict';
// K = 4. Enumerate the closed octant. All sites and jumps have small
// integer coordinates, so every graph decision here is exact.
const index=(x,y)=>100*y+x, X=k=>k%100,Y=k=>Math.floor(k/100);
const target=index(1,16), source=index(8,13), door=index(7,18);
const nameOf=k=>'('+X(k)+', '+Y(k)+')';
const square=k=>X(k)**2+Y(k)**2;
const edge=(p,q)=>p!==q && (X(p)-X(q))**2+(Y(p)-Y(q))**2<=4;
const sieve=Array(401).fill(true);
sieve[0]=sieve[1]=false;
for (let d=2;d<=20;d++) if(sieve[d])for(let n=d*d;n<=400;n+=d)sieve[n]=false;
const sites=[0];
for(let x=0;x<=20;x++)for(let y=x;y<=20;y++){
  const p=index(x,y);
  if(square(p)<=400&&(x?sieve[square(p)]:y%4===3&&sieve[y])) sites.push(p);
}
function flood(vertices,seeds,canStep) {
  const seen=new Map(seeds.map(p=>[p,[p]]));
  for(const [p,path] of seen)for(const q of vertices)
    if(!seen.has(q)&&canStep(p,q))seen.set(q,[...path,q]);
  return seen;
}
function cut() {
  const disk=sites.filter(p=>square(p)<=256);
  const kept=disk.filter(p=>square(p)>=196);
  const origin=flood(disk,[0],edge);
  const marked=kept.filter(p=>origin.has(p));
  const classes=kept.map(p=>{
    const reach=flood(disk,[p],edge);
    return kept.find(q=>reach.has(q));
  });
  return {kept,marked,classes};
}
const handoff=cut();
function resume(M,mode) {
  if (!Number.isInteger(M)||M<257||M>400||!['full','seed','drop','links'].includes(mode))
    throw new Error('unknown experiment');
  const {kept,marked,classes}=handoff;
  const old=mode==='drop'?marked:kept;
  const seeds=mode==='seed'?old:marked;
  const fresh=sites.filter(p=>256<square(p)&&square(p)<=M);
  const live=[...old,...fresh].sort((a,b)=>square(b)-square(a));
  const link=(p,q)=>{
    if (square(p)>256||square(q)>256) return edge(p,q);
    return mode!=='links'&&classes[kept.indexOf(p)]===classes[kept.indexOf(q)];
  };
  const paths=flood(live,seeds,link);
  // Draw an actual old walk for every use of the stored relation.
  // Only the drawing ever needs to look at the old disk again.
  const path=paths.get(target)||[];
  const route=path.flatMap((p,k)=>{
    if (!k || edge(path[k-1],p)) return [p];
    return flood(sites.filter(t=>square(t)<=256),[path[k-1]],edge).get(p).slice(1);
  });
  return {M,mode,old,seeds,live,paths,route};
}
