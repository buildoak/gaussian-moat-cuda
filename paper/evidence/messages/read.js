'use strict';
// A second reader, using only BigInt, the two five-byte numbers and
// one fixed-width string for each of the 33 jobs. No prime data.
const ways=[[1n]], base=[1n];
function D(n,b) {
  if(!n)return 1n;
  if(!ways[n])ways[n]=[];
  if(ways[n][b]===undefined)ways[n][b]=BigInt(b)*D(n-1,b)+D(n-1,b+1);
  return ways[n][b];
}
function M(n) {return D(n,2)+1n;}
function four(n) {return BigInt((n+1)*(n+2)*(n+3)/6);}
for(let n=0;n<=192;n++)base.push(base[n]+four(n)*M(n));
function readNames(n,k) {
  if(k===D(n,2))return null;
  if(k<0n || k>=M(n))throw new Error('not a partition');
  let b=2;
  const steps=[];
  for(let left=n-1;left>=0;left--) {
    const unit=D(left,b), start=k;
    const fresh=k>=BigInt(b)*unit;
    const x=fresh?b:Number(k/unit);
    k-=BigInt(x)*unit;
    steps.push({start,b,unit,x,fresh,k});
    if(fresh)b++;
  }
  if(k!==0n)throw new Error('unexpected remainder');
  return steps;
}
function readLetter(hex) {
  if(!/^[a-f0-9]{226}$/.test(hex))throw new Error('expected 113 bytes');
  const total=BigInt('0x'+hex);
  if(total===0n)throw new Error('failure report');
  const n=base.findIndex(x=>x>total)-1;
  if(n<0 || n>192)throw new Error('unassigned number');
  let index=Number((total-base[n])/M(n));
  const steps=readNames(n,(total-base[n])%M(n));
  const names=steps?steps.map(s=>s.x):Array(n).fill(0);
  const lists=[];
  for(let count=3;count>0;count--){
    let size=0;
    for(;;) {
      const m=names.length-size;
      const block=count===3?(m+1)*(m+2)/2:count===2?m+1:1;
      if(index<block)break;
      index-=block;
      size++;
    }
    lists.push(names.splice(0,size));
  }
  lists.push(names);
  return {lists,yes:steps===null};
}
function readAll(data,mode) {
  const tiles=new Map(), g=new Map();
  function edge(a,b) {
    for(const [v,w] of [[a,b],[b,a]]){
      if(!g.has(v))g.set(v,new Set());
      g.get(v).add(w);
    }
  }
  for(const [i,j,h] of data) {
    const name=i+','+j;
    if(tiles.has(name))throw new Error('duplicate');
    const {lists,yes}=readLetter(h);
    if(yes)edge(0,1);
    // A terminal stays the same everywhere. Split only unmarked classes.
    const split=mode==='middle'?name==='4,9':mode!=='all';
    const part=lists.map((row,f)=>row.map(x=>x<2?x:name+'/'+(split?f:'')+'/'+x));
    if(name==='4,9' && mode==='one')edge(part[0][0],part[1][0]);
    tiles.set(name,part);
  }
  function pair(a,b) {
    if(a.length!==b.length)throw new Error('length mismatch');
    a.forEach((x,k)=>edge(x,b[k]));
  }
  for(const [i,j] of data) {
    const faces=tiles.get(i+','+j);
    const top=tiles.get(i+','+(j+1)),right=tiles.get((i+1)+','+j);
    if(top)pair(faces[1],top[0]);
    if(right)pair(faces[3],right[2]);
  }
  const seen=new Set([0]);
  for(const v of seen)for(const u of g.get(v)||[])seen.add(u);
  return seen.has(1);
}
