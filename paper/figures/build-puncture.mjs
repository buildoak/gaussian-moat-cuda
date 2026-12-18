// Figure 58. Find the small component in the plane before folding.
import assert from 'node:assert/strict';
import {ink,green,red,gray,text,mid,path,dot,line,write} from './build.mjs';
const y0=66899419;
const dist=([x,y],[u,v])=>(x-u)**2+(y-v)**2;
function power(a,e,n){
  let x=1n;
  for(;e;e>>=1n,a=a*a%n)if(e&1n)x=x*a%n;
  return x;
}
function keep([x,y]){
  if(!x){
    if((y0+y)%4!==3)return false;
    for(let i=3;i*i<=y0+y;i+=2)if((y0+y)%i===0)return false;
    return true;
  }
  const n=BigInt(x)**2n+BigInt(y0+y)**2n;
  if(n%2n===0n||power(2n,n-1n,n)!==1n)return false;
  // Verify every survivor by strong tests with twelve prime bases.
  let d=n-1n;
  while(d%2n===0n)d>>=1n;
  for(const a of [2n,3n,5n,7n,11n,13n,17n,19n,23n,29n,31n,37n]){
    let v=power(a,d,n);
    if(v===1n)continue;
    for(let e=2n*d;e<n-1n&&v!==n-1n;e*=2n)v=v*v%n;
    assert.equal(v,n-1n);
  }
  return true;
}
const vertices=[[0,0]], checked=new Set(['0,0']);
assert(keep(vertices[0]));
for(const [x,y] of vertices){
  for(let a=x-6;a<=x+6;a++)for(let b=y-6;b<=y+6;b++){
    const v=[a,b];
    if(dist(v,[x,y])>36||checked.has(v.join()))continue;
    checked.add(v.join());
    if(keep(v))vertices.push(v);
  }
  assert(vertices.length<=11);
}
const edges=vertices.flatMap((a,i)=>vertices.slice(i+1).filter(b=>dist(a,b)<=36).map(b=>[a,b]));
assert.deepEqual([checked.size,vertices.length,edges.length],[415,11,22]);
assert.equal(vertices.filter(([x])=>x>=0).length,7);
assert(vertices.some(([x,y])=>x===0&&y===4));

let s='';
const W=1000,H=415,unit=17.8;
function panel(j,heading,inSet,expect){
  const x0=[189,519,853][j];
  const xy=([x,y])=>[x0+x*unit,148-y*unit];
  const across=([a,b])=>inSet(a)!==inSet(b);
  assert.equal(edges.filter(across).length,expect);
  const accent=expect?red:green;
  s+=mid(x0-12,30,heading,23,ink,700);
  s+=line([x0,54],[x0,381],'#9AAFB7',1.4,'4 5');
  if(!j){
    for(const y of [4,0,-12]){
      s+=text(x0-48,xy([0,y])[1]+6,'66,899,'+(419+y),18,gray,'end');
      s+=line([x0-42,xy([0,y])[1]],[x0-13,xy([0,y])[1]],gray,1.3);
    }
  }
  for(const [a,b] of edges.filter(e=>!across(e)))
    s+=line(xy(a),xy(b),'#7C919D',2);
  for(const [a,b] of edges.filter(across))
    s+=line(xy(a),xy(b),red,4.5);
  for(const v of vertices){
    const [x,y]=xy(v);
    s+=dot([x,y],8.6,'white');
    s+=dot([x,y],6,inSet(v)?green:'white',inSet(v)?green:ink,2.7);
  }
  s+=mid(x0-12,404,expect?'5 jumps change colour':'No jump changes colour',20,accent,700);
}
panel(0,'All eleven coloured',()=>true,0);
panel(1,'Erase just one',([x,y])=>x!==0||y!==0,5);
panel(2,'Uncolour all eleven',()=>false,0);
for(const a of [340,673])s+=path('M'+a+' 12 V406','#D1DBDE',1.5);
write('puncture.svg',W,H,'One hole or eleven',
  'One component reflected across the vertical axis. Filled circles are coloured sites. Empty circles are uncoloured. Erasing the middle axis prime makes five legal jumps across the boundary. Erasing this whole component repairs the boundary test.',s);
