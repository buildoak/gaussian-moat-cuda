// Count a ring twice. This example uses all lattice sites, without a prime test.
import assert from 'node:assert/strict';
import {ink,gray,blue,green,red,text,mid,line,dot,path,box,write} from './build.mjs';

const ns=Array.from({length:15},(_,i)=>i);
const all=ns.flatMap(x=>ns.map(y=>[x,y]));
const n=([x,y])=>x*x+y*y;
const inside=([x,y])=>x<=y&&n([x,y])<=12**2;
const sites=all.filter(p=>inside(p)&&n(p)>=11**2);
const corners=all.filter(([x,y])=>x%2===0&&y%2===0&&inside([x,y]));
const inner=corners.filter(p=>n(p)<11**2);
const axis=inner.filter(([x])=>x===0);
const extra=sites.filter(([x,y])=>x===y&&x%2===0);
const square=([i,j])=>sites.filter(([x,y])=>2*i<=x&&x<=2*i+2&&2*j<=y&&y<=2*j+2);
const tiles=all.filter(t=>square(t).length);
assert.deepEqual([corners.length,inner.length,axis.length,extra.length],[20,17,6,1]);
assert.deepEqual([tiles.length,sites.length],[10,10]);
assert.deepEqual(square([1,5]),[[2,11],[3,11],[4,11]]);
assert.deepEqual(square([0,6]),[[0,12]]);
assert.deepEqual(square([4,3]),[[8,8]]);

const light='#D4DFE3',mint='#E3F3EE',cream='#FCEFDF';
let s='';
const panel=(u,v,d)=>(x,y)=>[u+x*d,v-y*d];
const ring=(xy,d,max=8)=>{
  const y=(x,r)=>Math.sqrt(r*r-x*x);
  const arc=(r,u,v)=>' A '+(r*d)+' '+(r*d)+' 0 0 '+(u?0:1)+' '+xy(u?0:v,u?r:y(v,r));
  const end=r=>Math.min(max,r/Math.SQRT2);
  s+=path('M '+xy(0,12)+arc(12,0,end(12))+' L '+xy(end(11),y(end(11),11))+
          arc(11,1,end(11))+' Z','none',0,'','#8DDAC6');
  for(const r of [11,12])s+=path('M '+xy(0,r)+arc(r,0,end(r)),green,1.7);
};

const left=panel(50,251,15.4);
s+=mid(146,26,'The corners',24,ink,700);
for(let i=0;i<=10;i+=2)s+=line(left(i,i),left(i,12),light,1.8);
for(let j=0;j<=12;j+=2)s+=line(left(0,j),left(Math.min(10,j),j),light,1.8);
s+=line(left(0,0),left(10,10),gray,1.7,'5 4');
ring(left,15.4,10);
for(const [x,y] of corners)s+=dot(left(x,y),5.9,n([x,y])>=121?green:x?ink:blue,'white',1.2);
s+=line(left(0,0),left(0,10),blue,2);
for(const y of [0,6,12])s+=text(32,left(0,y)[1]+6,y,19,gray,'end');
s+=text(134,204,'20 in all',20,ink,'start',650);
s+=text(134,231,'17 inside',20,ink,'start',650);
s+=text(134,258,'6 of 17 on axis',20,blue,'start',650);
s+=line([289,14],[289,258],light,1.5);
const xy=panel(359,390,23);
s+=mid(481,26,'Ten squares',24,ink,700);
for(const [i,j] of tiles){
  const [x,y]=xy(2*i,2*j+2);
  const edge=(i===4&&j===3)||(i===0&&j===6);
  s+=box(x,y,46,46,edge?cream:i===1?'#E9F1FD':mint);
}
ring(xy,23,10);
for(const [i,j] of tiles){
  const [x,y]=xy(2*i,2*j+2);
  s+=path('M '+[x,y]+'h46v46h-46Z',gray,1.65);
}
s+=line(xy(6,6),xy(10,10),gray,1.6,'5 5');
for(const [i,j] of [[0,6],[4,3],[1,5]]){
  const [x,y]=xy(2*i,2*j+2);
  s+=path('M '+[x,y]+'h46v46h-46Z',i===1?blue:red,3.6);
}
for(const [x,y] of sites)s+=dot(xy(x,y),5.4,ink,'white',1.4);
for(const y of [6,8,10,12,14])s+=text(340,xy(0,y)[1]+6,y,18,gray,'end');
for(const x of [0,2,4,6,8,10])s+=mid(xy(x,6)[0],276,x,18,gray);
s+=path('M '+xy(3,12)+'v-30h95',blue,2.4);
s+=text(531,91,'This one',20,blue,'start',650);
s+=line([646,14],[646,258],light,1.5);

const zoom=panel(561,961,75);
s+=mid(818,26,'Which corner is in?',24,ink,700);
s+=box(711,61,150,150,'#F4F8FD');
for(let a=2;a<=4;a++)s+=line(zoom(a,10),zoom(a,12),light,1.8);
for(let b=10;b<=12;b++)s+=line(zoom(2,b),zoom(4,b),light,1.8);
const end=(r,x)=>zoom(x,Math.sqrt(r*r-x*x));
s+=path('M '+end(12,2)+'A900 900 0 0 1 '+end(12,4)+' L '+end(11,4)+
        'A825 825 0 0 0 '+end(11,2)+'Z',green,1.8,'','#8DDAC6');
s+=path('M '+zoom(2,12)+'h150v150h-150Z',blue,3.5);
for(let x=2;x<=4;x++)for(let y=10;y<=12;y++){
  const hit=n([x,y])>=121&&n([x,y])<=144;
  s+=dot(zoom(x,y),hit?7:5.3,hit?ink:'white',hit?'white':blue,1.8);
}
for(const y of [10,11,12])s+=text(691,zoom(2,y)[1]+6,y,19,gray,'end');
for(const x of [2,3,4])s+=mid(zoom(x,10)[0],248,x,19,gray);
for(const [y,word] of [[12,'Out'],[11,'In'],[10,'Out']])
  s+=text(891,zoom(2,y)[1]+7,word,22,y===11?green:ink,'start',650);
write('ten.svg',976,285,'Ten squares and ten dots',
  'The octant from radius 11 to 12 on a grid of side 2. The left panel shows 20 grid corners including 17 strictly inside the inner disk. The middle shows all ten active squares and all ten lattice sites in the ring. The two orange squares touch at one point each. The blue square contains three sites, all at height 11. Both rows of corners miss the ring.',s);
