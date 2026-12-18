// Only the location of the two farms and the endpoints are supplied.
export function survey(){
  const prime=n=>{
    if(n<2)return false;
    for(let d=2;d*d<=n;d++)if(n%d===0)return false;
    return true;
  };
  const dots=[];
  for(let y=8656;y<=8669;y++)for(let x=8593;x<=8613;x++)
    if(prime(x*x+y*y))dots.push([x,y]);
  const T=dots.filter(([x])=>x<=8606),U=dots.filter(([x])=>x>=8600);
  const strip=T.filter(p=>U.includes(p));
  const start=dots.find(([x,y])=>x===8599&&y===8656);
  const end=dots.find(([x,y])=>x===8608&&y===8667);
  const cost=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
  function visit(land,p,K){
    const seen=new Map([[p,[p]]]);
    for(const [v,walk] of seen)for(const w of land)
      if(cost(v,w)<=K&&!seen.has(w))seen.set(w,[...walk,w]);
    return seen;
  }
  function cheapest(land,p,q){
    for(let K=0;K<=cost(p,q);K++){
      const walk=visit(land,p,K).get(q);
      if(walk)return {K,walk};
    }
    throw Error('Missing direct jump');
  }
  // A port here and in the labels below always refers to K = 10.
  const ports=[];
  for(const p of strip)if(ports.every(s=>!s.has(p)))ports.push(visit(strip,p,10));
  const choices=ports.flatMap((s,i)=>strip.filter(p=>s.has(p)).map(p=>{
    const left=cheapest(T,start,p),right=cheapest(U,end,p);
    return {p,port:i+1,left,right,K:Math.max(left.K,right.K),
      walk:[...left.walk,...right.walk.slice(0,-1).reverse()],changes:[left.walk.length-1]};
  }));
  // Find a shortest road first, then choose who holds the pencil
  // on the shared stretches. Give the neighbour the pencil after one
  // jump. Get it back upon re-entry. Pass it on in the last port.
  const {K,walk}=cheapest(dots,start,end);
  const changes=[walk.findIndex(p=>ports[0].has(p)),walk.findIndex(p=>ports[1].has(p)),
                 walk.findLastIndex(p=>ports[2].has(p))];
  return {dots,T,U,strip,start,end,cost,choices,ports,three:{K,walk,changes}};
}
