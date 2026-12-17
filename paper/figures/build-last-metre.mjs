// Figure 29. A real fork in one annulus, then a magnified ruler for the outer circle.
import {ink,green,blue,red,gray,text,mid,path,dot,line,write} from './build.mjs';
import {recover} from './metre.mjs';
const {T,common,U,V,ends}=recover();
const w=1000,h=492,unit=3.95;
const xy=([x,y])=>[207+x*unit,51-y*unit];
const point=(a,i=-1)=>xy(a.at(i));
const shift=([a,b],x,y)=>[a+x,b+y];
const endLabel=(a,i,x,y,name,c)=>
  mid(...shift(point(a,i),x,y),name,23,c,700);

let s='';
s+=text(10,24,'The last two forks',23,ink,'start',700);
s+=line([475,9],[475,h-9],'#D7E1E6',1.6);
s+=line(xy([-4,4]),xy([65,-65]),gray,2,'6 6');
s+=mid(363,94,'a + b is constant',19,gray);
s+=path('M358 105 L358 117 L295 132',gray,1.5);

for(const [series,c] of [[T,green],[common,ink],[U,blue],[V,red]]){
  for(let i=1;i<series.length;i++)
    s+=line(point(series,i-1),point(series,i),c,3.2);
  for(const p of series)s+=dot(xy(p),3.8,c,'white',.9);
}
for(const [at,c] of [[point(common,0),ink],[point(common),ink],
                    [point(T),green],[point(U),blue],[point(V),red]])
  s+=dot(at,8,c,'white',2.4);
s+=endLabel(T,-1,18,1,'T',green);
s+=endLabel(U,-1,17,-3,'U',blue);
s+=endLabel(V,-1,19,5,'V',red);
s+=endLabel(common,0,17,-2,'F',ink);
s+=endLabel(common,-1,21,8,'G',ink);
s+=text(6,386,'Start at F',19,ink,'start',700);
s+=line([80,363],shift(point(common,0),-10,6),gray,1.4);
s+=line([15,469],[15+unit*20,469],ink,2)+line([15,464],[15,474],ink,2);
s+=line([15+unit*20,464],[15+unit*20,474],ink,2)+text(106,476,'20 units',19,gray);
s+=mid(241,207,'20 jumps to T',20,green,700);
s+=mid(242,245,'35 to U',20,blue,700);
s+=mid(242,277,'29 to V',20,red,700);

s+=text(505,24,'How much wider can the ring be?',23,ink,'start',700);
s+=text(505,62,'At width 184,847 all three paths cross.',21);
s+=text(505,93,'Move the outer circle one unit out.',21);
const x0=551,dx=406;
for(const t of [0,.25,.5,.75,1]){
  const x=x0+t*dx;
  s+=line([x,147],[x,380],t===0||t===1?'#93A7B3':'#D1DCE3',1.6,t===0||t===1?'':'4 6');
  s+=mid(x,409,t===0?'0':'+'+t,20,gray);
}
for(const [i,name,c] of [[0,'T',green],[1,'U',blue],[2,'V',red]]){
  const y=190+84*i;
  const f=ends[i]/1e12;
  const x=x0+dx*f;
  s+=mid(516,y+7,name,25,c,700);
  s+=line([x0,y],[x0+dx,y],'#DDE5EA',3);
  s+=line([x0,y],[x,y],c,6)+dot([x,y],7.5,c,'white',2);
  s+=text(x,y-17,'+'+f.toFixed(3),21,c,'end',700);
}
s+=text(505,450,'Each dot marks the last position at which',20,ink);
s+=text(505,479,'that prime still belongs to the outer collar.',20,ink);
write('last-metre.svg',w,h,'Three finishes in the last unit of width',
  'The route at F divides. One branch reaches T. The other divides at G and reaches U or V. '+
  'T, U and V lie on a straight line. The real width thresholds beyond 184847 are about 0.915, '+
  '0.427 and 0.249 respectively. The chart shows the three routes only.',s);
