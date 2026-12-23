// §F.4. Recover all possible landings from three starting points.
// Coordinates in the drawing are small. Norms and powers use BigInt.
export const P=[-1,38], Q=[3,74], R=[1,54], X=[-8,61], A=[-6,59], Y=[6,59];
export const first=[P,[-5,40],[-11,40],[-15,42],[-19,44],[-19,48],[-23,52],[-22,57],[-18,59],[-13,62],X];
export const last=[Y,[7,64],[12,67],[12,71],[10,73],[7,76],Q];
export const middle=[[-4,63],[1,60]];
export const paths=[
  [...first,A,...middle,...last],
  [...first,...middle,...last],
  [...first,...middle,R,[4,55],...last]
];
export const key=p=>p.join(',');
export function norm([d,h]){
  const a=20000000n+BigInt(d), b=70206976n+BigInt(h);
  ensure(0n<a&&a<b,'Point outside the open octant');
  return a*a+b*b;
}
export const sq=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
function ensure(ok, why){if(!ok)throw new Error(why)}
function power(a,k,n){
  let z=1n;
  while(k>0n){
    if(k%2n)z=(z*a)%n;
    a=(a*a)%n;
    k/=2n;
  }
  return z;
}
export function graph(source){
  const primes=new Set(), sites=new Map(), absent=new Map();
  for(const [value,base,factors] of source.lucas){
    ensure([value,base,...factors].every(Number.isSafeInteger),'Nonintegral data');
    const n=BigInt(value),a=BigInt(base),fs=factors.map(BigInt);
    ensure(!primes.has(n),'Duplicate certificate');
    ensure(fs.every(q=>primes.has(q))&&fs.reduce((p,q)=>p*q,1n)===n-1n,'Incomplete factorisation');
    ensure(0n<a&&a<n&&power(a,n-1n,n)===1n,'Failed power test');
    for(const q of fs)ensure(power(a,(n-1n)/q,n)!==1n,'Order is too small');
    primes.add(n);
  }
  for(const p of source.primes){
    ensure(p.length===2&&p.every(Number.isSafeInteger)&&primes.has(norm(p)),'Unproved prime');
    ensure(!sites.has(key(p)),'Repeated prime');
    sites.set(key(p),p);
  }
  for(const [x,y,d] of source.omitted){
    const n=norm([x,y]), f=BigInt(d);
    ensure([x,y,d].every(Number.isSafeInteger)&&f>1n&&f<n&&n%f===0n,'Bad divisor');
    ensure(!absent.has(key([x,y])),'Repeated exclusion');
    ensure(!sites.has(key([x,y])),'Inconsistent classification');
    absent.set(key([x,y]),d);
  }
  ensure(sites.size===97&&absent.size===2609&&primes.size===578,'Incomplete inventory');
  const used=new Set();
  function ball(p,r){
    const steps=new Map([[key(p),0]]);
    for(const [v,j] of steps){
      if(j===r)continue;
      const [x,y]=sites.get(v);
      for(let i=-6;i<=6;i++)for(let h=-6;h<=6;h++){
        if(i*i+h*h>36)continue;
        const k=key([x+i,y+h]);
        used.add(k);
        ensure(sites.has(k)||absent.has(k),'Missing neighbour');
        if(!steps.has(k)&&sites.has(k))steps.set(k,j+1);
      }
    }
    return steps;
  }
  for(const path of paths){
    ensure(path.every(p=>sites.has(key(p)))&&path.slice(1).every((q,i)=>sq(path[i],q)<=36),'Bad route');
    ensure(new Set(path.map(key)).size===path.length,'Repeated point');
  }
  const tables=[[P,9,Q,9],[P,9,R,3],[R,3,Q,4]].map(([p,r,q,s])=>{
    const a=ball(p,r), b=ball(q,s);
    for(const k of a.keys())ensure(!b.has(k),'A shorter walk may exist');
    const edges=[];
    for(const [v,j] of a)for(const [w,k] of b)
      if(j===r&&k===s&&sq(sites.get(v),sites.get(w))<=36)edges.push([sites.get(v),sites.get(w)]);
    ensure(edges.length,'No joining jump');
    return {p,q,r,s,a,b,edges};
  });
  ensure(used.size===sites.size+absent.size,'Extra sites');
  return {sites,absent,tables};
}
