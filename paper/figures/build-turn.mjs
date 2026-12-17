// Compare long-distance connectivity with a single, local report.
import {ink,green,red,blue,text,mid,dot,line,box,write} from './build.mjs';
import {turn,d2} from './turn.mjs';

const {layers,full,pair,Z}=turn();
const pale='#eef4f5', copper='#fff1e8', mint='#d7ece6';
let s=box(18,65,525,374,pale)+box(569,65,413,374,pale);
s+=text(18,34,'All 720 shortest walks',26,ink,'start',700);
s+=text(569,34,'The last nine jumps',26,ink,'start',700);
const A=([x,y])=>[432+x*5.52,97-y*5.52];
const B=([x,y])=>[565+(x+74)*12.3,89-(y+34)*12.3];

function background(xy,xmin){
  const x0=xy([-54,0])[0],x1=xy([-49,0])[0];
  let r=box(xmin,65,x0-xmin,374,copper)+box(x0,65,x1-x0,374,mint);
  r+=line([x1,65],[x1,439],ink,2);
  r+=line([x0,65],[x0,439],green,2,'6 5');
  return r;
}
s+=background(A,18)+background(B,569);
const cut=B([-66,0])[0],fence=B([-49,0])[0],edge=B([-54,0])[0];
s+=line([cut,65],[cut,439],blue,2,'2 6');
s+=mid((fence+edge)/2,120,'5',20,green,700);
s+=line([edge+6,130],[fence-6,130],green,2);
s+=line([edge+6,125],[edge+6,135],green,2);
s+=line([fence-6,125],[fence-6,135],green,2);

const key=new Set(layers.flat().map(p=>p.join()));
for(const level of full)for(const p of level){
  if(key.has(p.join()))continue;
  const [x,y]=A(p);
  if(x>22&&x<539&&y<435)s+=dot([x,y],2.3,'#aabac0');
}
function roads(xy,first,radius,width){
  let r='';
  for(let i=first;i<43;i++){
    for(const p of layers[i])for(const q of layers[i+1]){
      if(d2(p,q)<=34)r+=line(xy(p),xy(q),p[0]<-54||q[0]<-54?red:green,width);
    }
  }
  for(const p of layers.slice(first).flat()){
    r+=dot(xy(p),radius,p[0]<-54?red:green,'white',radius<5?1.1:1.8);
  }
  return r;
}
s+=roads(A,0,3.75,2.5);
s+=line(A(pair[0]),A(pair[1]),ink,2.7);
for(const p of pair)s+=dot(A(p),5,ink,'white',1.6);
s+=text(492,97,'P',20,ink,'start',700)+text(496,127,'Q',20,ink,'start',700);
s+=dot(A([0,0]),7,green,'white',2)+text(404,101,'E',22,green,'start',700);
s+=dot(A(Z),7,green,'white',2)+text(179,419,'Z',22,green,'start',700);
s+=text(173,94,'Fence',19,ink,'start',700);
s+=text(28,94,'Outside',19,red,'start',700);
s+=text(28,118,'the halo',19,red,'start',700);

s+=roads(B,34,6.6,3.6);
const label=(step,X,Y,c,what=step)=>{
  const [x,y]=B(layers[step][0]);
  return mid(x+X,y+Y,what,20,c,700);
};
s+=label(34,25,4,green)+label(35,-6,-16,red);
s+=label(38,-26,6,red)+label(41,1,26,red)+label(42,21,9,green);
s+=dot(B(Z),9,green,'white',2)+label(43,24,5,green,'Z');
s+=line([cut,415],[fence,415],blue,2)+line([cut,408],[cut,422],blue,2);
s+=line([fence,408],[fence,422],blue,2)+box(742,402,59,26,pale)+mid(771,422,'17',21,blue,700);
s+=dot([27,465],5,green)+text(43,472,'Inside the halo',19,ink);
s+=dot([209,465],5,red)+text(225,472,'Outside',19,ink);
s+=dot([328,465],3,'#aabac0')+text(342,472,'Other reached primes',19,ink);
s+=line([571,466],[596,466],green,2,'6 5')+text(605,472,'Margin in use',19,ink);
s+=line([764,466],[789,466],blue,2,'2 5')+text(798,472,'First that works',19,ink);
s+=line([18,493],[982,493],'#c4d2d7',1.5);
s+=text(18,524,'Distance from E in jumps',19,ink,'start',700);
s+=text(18,558,'Nearest to fence, in units',19,ink);
for(let d=35;d<=41;d++){
  const x=333+(d-35)*100,n=Math.min(...full[d].map(p=>-49-p[0]));
  if(d===38)s+=box(x-37,501,74,68,'#e5edf8');
  s+=mid(x,524,d,19,ink,700)+mid(x,558,n,22,d===38?blue:red,700);
}
write('turn.svg',1000,576,'Forty-three jumps to a prime on the same farm',
  'The first prime lies eight units left of an isolated pair. All shortest routes to Z go past the margin twice. Even the nearest point at graph distance 38 is 17 units west of the fence.',s);
