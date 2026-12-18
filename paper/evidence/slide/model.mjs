/*
 * The example in §3.3. Everything here is small enough for trial division
 * and all pairs. The letter on a port is a name for the drawing only.
 */
const sq = (p,q=[0,0]) => (p[0]-q[0])**2+(p[1]-q[1])**2;
const adjacent = (p,q) => sq(p,q)>0 && sq(p,q)<=4;
const nearStart = p => sq(p)<=37**2;
const nearEnd = p => sq(p)>=46**2;
function isPrime(n){
  if(n<2)return false;
  for(let f=2;f*f<=n;f++)if(n%f===0)return false;
  return true;
}
function annulus(){
  const dots=[];
  for(let y=0;y<=48;y++)for(let x=0;x<=y;x++){
    const n=x*x+y*y;
    if(n<35**2 || n>48**2)continue;
    if(x?isPrime(n):y%4===3&&isPrime(y))dots.push([x,y]);
  }
  return dots;
}
function blocks(points){
  const left=new Set(points),answer=[];
  for(const v of points){
    if(!left.delete(v))continue;
    const block=[v];
    for(const p of block)for(const q of left)if(adjacent(p,q)){
      block.push(q);
      left.delete(q);
    }
    answer.push(block);
  }
  return answer;
}
const sorted=ps=>ps.slice().sort(([x,y],[a,b])=>y-b||x-a);
const sets=ps=>blocks(sorted(ps)).map(sorted);
const key=ps=>JSON.stringify(ps);
function farm(x,y,dots,names){
  const halo=dots.filter(([a,b])=>a>=x-2&&a<=x+7&&b>=y-2&&b<=y+7);
  const groups=sets(halo);
  const strip=halo.filter(([a])=>Math.abs(a-25)<=2);
  const entries=sets(strip).map((points,j)=>{
    const label=groups.findIndex(g=>g.includes(points[0]))+1,group=groups[label-1];
    const name=names.get(key(points));
    if(!name || !points.every(p=>group.includes(p)))throw Error('Unexpected port');
    return {number:j+1,name,points,label,i:group.some(nearStart),o:group.some(nearEnd)};
  });
  return {x,y,halo,groups,strip,entries};
}
export function slide(leftUp=1,rightUp=0,byPrime=false){
  const dots=annulus(),ends=sets(dots);
  const pools=[30,31].map(y=>sets(dots.filter(([a,b])=>Math.abs(a-25)<=2&&b>=y-2&&b<=y+7)));
  const names=new Map([...new Set(pools.flat().map(key))].map((k,i)=>[k,'ABCDE'[i]]));
  const left=farm(20,30+leftUp,dots,names),right=farm(25,30+rightUp,dots,names);
  const pairs=[];
  for(const a of left.entries)for(const b of right.entries){
    const same=a.points.some(p=>b.points.includes(p));
    if(byPrime?same:a.number===b.number)pairs.push({a,b,same});
  }
  // Join all the local classes, including any transitive connections.
  const classes=[...left.groups,...right.groups].map(g=>new Set(g));
  const node=(side,label)=>classes[(side?left.groups.length:0)+label-1];
  for(const {a,b} of pairs){
    const A=node(0,a.label),B=node(1,b.label);
    if(A===B)continue;
    for(const p of B)A.add(p);
    for(const [j,block] of classes.entries())if(block===B)classes[j]=A;
  }
  const joins=points=>points.some(nearStart)&&points.some(nearEnd);
  const shown=sorted(Array.from(new Set([...left.halo,...right.halo])));
  const visible=sets(shown);
  const all=ends.some(joins),local=visible.some(joins);
  const inferred=classes.some(g=>joins([...g]));
  const pathI=[[20,31],[20,33],[21,34],[22,35],[24,35],[26,35]];
  const pathO=[[26,31],[27,32],[28,33],[29,34],[29,36]];
  return {dots,ends,shown,visible,left,right,pairs,all,local,inferred,byPrime,pathI,pathO};
}
