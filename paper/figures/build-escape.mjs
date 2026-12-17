// A local redraw of eleven rows of the K = 26 set in John Tinsman,
// Gaussian Prime Moat Certificates: K20–K40, doi:10.5281/zenodo.24600452,
// CC BY 4.0. Coordinates below use his ordering. See verification/compare-curves/.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,blue,red,gray,text,mid,path,dot,line,box,write} from './build.mjs';

const x=968430,y=270458;
const inside=[968478,968459,968459,968431,968431,968431,968431,968429,968425,968423,968422];
const open=(u,v)=>x+u>=inside[v+3];
const norm=(u,v)=>BigInt(x+u)**2n+BigInt(y+v)**2n;
const trial=n=>{
  const m=Number(n);
  assert(Number.isSafeInteger(m));
  if(m%2===0)return 2;
  for(let k=3;k*k<=m;k+=2)if(m%k===0)return k;
  return 0;
};
const n=norm(3,0);
assert.equal(n,710989n*1421977n);
assert.equal(norm(0,3),1011005817421n);
assert.equal(trial(norm(0,3)),0);
assert(open(3,0)&&!open(0,3));
const d=(n-1n)/4n;
assert.equal(d%2n,1n);
function residues(b){
  let a=1n;
  for(let p=d;p;p>>=1n){
    if(p&1n)a=a*b%n;
    b=b*b%n;
  }
  return [a,a*a%n];
}
assert.deepEqual(residues(2n),[836512575355n,n-1n]);
let h=n;
for(const a of [0x45d9f3b3335b369n,0x3335b36945d9f3bn])
  h=BigInt.asUintN(64,((h>>32n)^h)*a);
const idx=Number(((h>>32n)^h)&0x3ffffn);
const src=readFileSync(new URL('../../tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/fj64_table.cuh',import.meta.url),'utf8');
const table=src.split('kFj64Table[262144] = {')[1].split('};')[0].match(/\d+/g);
assert.equal(idx,45376);
assert.equal(table.length,262144);
assert.equal(table[idx],'155');
assert.deepEqual(residues(BigInt(table[idx])),[574619176834n,679216323569n]);

const step=24, mx=244, my=244;
const grid=(a,b)=>[mx+a*step,my-b*step];
const border='#7e919c',ice='#e5edf8',mint='#d9f0e9';
let s=text(6,28,'Can I jump out here?',24,ink,'start',700);
const primes=[];
for(let b=-3;b<=7;b++){
  for(let a=-8;a<=10;a++){
    const [u,v]=grid(a,b);
    s+=box(u-12,v-12,24,24,open(a,b)?mint:ice);
    if(!trial(norm(a,b)))primes.push([a,b]);
  }
}
assert.deepEqual(primes,[[-2,-3],[7,2],[-4,3],[0,3],[6,3],[-5,4],[-8,5]]);
for(const p of primes)for(const q of primes)if(open(...p)!==open(...q))
  assert((p[0]-q[0])**2+(p[1]-q[1])**2>26);
const first=b=>Math.min(10.5,Math.max(-8.5,inside[b+3]-x-.5));
for(let a=-8.5;a<=10.5;a++)s+=line(grid(a,-3.5),grid(a,7.5),'white',1.15);
for(let b=-3.5;b<=7.5;b++)s+=line(grid(-8.5,b),grid(10.5,b),'white',1.15);
let steps='M'+grid(first(-1),-.5);
for(let b=0;b<=7;b++){
  steps+=' L'+grid(first(b),b-.5)+' V'+grid(first(b),b+.5)[1];
}
s+=path(steps,ink,2.1);
for(const a of [-8,-4,0,3,6,10])s+=mid(grid(a,0)[0],350,String(a).replace('-','−'),18,gray);
for(const b of [-3,0,3,6])s+=text(27,grid(0,b)[1]+6,String(b).replace('-','−'),18,gray,'end');
s+=mid(129,240,'Outside',20,blue,700)+mid(405,113,'Inside',20,green,700);
for(const [a,b] of primes)s+=dot(grid(a,b),6.7,open(a,b)?green:blue,'white',1.7);
s+=line(grid(3,0),grid(0,3),red,3.6);
s+=path('M267 204 L256 184 L276 194',red,3.5);
s+=dot(grid(0,3),8,blue,'white',2)+dot(grid(3,0),10,'white',red,2.7);
for(const sign of [-1,1])s+=line([311,244+5*sign],[321,244-5*sign],red,2.8);
s+=text(332,237,'A',20,red,'start',700)+text(214,192,'B',20,blue,'start',700);
s+=text(10,392,'Add 968,430 across and 270,458 up.',19,gray);
s+=dot([18,424],6,blue)+dot([36,424],6,green);
s+=text(53,431,'Gaussian primes',19,ink);
s+=line([516,9],[516,436],'#cfdbdf',1.5);
s+=text(541,28,'Three left, three up',24,ink,'start',700);
s+=text(541,77,'B   (968430, 270461)',21,blue,'start',700);
s+=text(541,109,'A perfectly good place to land.',20,ink);
s+=text(541,163,'A   (968433, 270458)',21,red,'start',700);
s+=text(541,195,'The norm is 1,011,010,005,253.',20,ink);
s+=box(540,220,414,107,'#f1f5f6');
s+=text(556,251,'Strong test',19,gray,'start',600);
s+=text(558,285,'Base 2',20,ink)+text(751,285,'Pass',20,green,'start',700);
s+=text(558,312,'Base 155',20,ink)+text(751,312,'Fail',20,red,'start',700);
s+=text(541,374,'710,989 × 1,421,977',25,red,'start',700);
s+=text(541,409,'We cannot take off from A.',21,ink,'start',600);
write('escape.svg',974,448,'Three to the left and three up',
      'A local view of the region for K = 26, from John Tinsman, doi:10.5281/zenodo.24600452, CC BY 4.0. Three left and three up takes us from the inside to the outside. The takeoff site has a composite norm.',s);
