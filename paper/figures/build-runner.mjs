// Two enlargements of the actual enclosure. The two highlighted landing
// columns in Figure 69 are six and four units west of the same point.
import assert from 'node:assert/strict';
import {ink,gray,green,blue,red,text,mid,box,line,path,dot,write} from './build.mjs';
import {walk,lone,west,tip,advance,prime,norm,colour,outline,distance} from '../evidence/runner/data.mjs';

const grid='#BDCDD4',pale='#C8E8DE',apricot='#EDAD85',tint='#F7DCCA';
function ruler(x,y,w,n){
  return line([x,y],[x+w,y],gray,2)+line([x,y-6],[x,y+6],gray,2)+
    line([x+w,y-6],[x+w,y+6],gray,2)+text(x+w+12,y+7,n+' units',20,gray);
}
const trace=(points,col,width)=>path('M'+points.join('L'),col,width);
function local(){
  const u=10.6,pt=(i,j)=>[157+u*i,232-u*j];
  const a=pt(0,0),b=pt(19,-13);
  let s=mid(247,30,'The two nearest primes',25,ink,700);
  for(let i=-10;i<=30;i+=5)s+=line(pt(i,-17),pt(i,12),grid,1,'3 5');
  for(let j=-15;j<=10;j+=5)s+=line(pt(-12,j),pt(30,j),grid,1,'3 5');
  s+=ruler(30,68,6*u,6);
  s+=dot(a,6*u,'#FFF0E8',red,2.4);
  for(let i=-12;i<=30;i++)for(let j=-17;j<=12;j++){
    if(!prime(advance(lone,i,j)))continue;
    if(i||j)assert(i*i+j*j>36);
    s+=dot(pt(i,j),4.1,gray);
  }
  const route=walk.slice(0,6).map(([x,y])=>pt(x-lone[0],y-lone[1]));
  assert.deepEqual(route[0],b);
  s+=trace(route,blue,4.6);
  for(const z of route)s+=dot(z,6.7,blue,'white',1.7);
  s+=dot(b,10,green,'white',2.1)+dot(a,10,red,'white',2.1);
  s+=line([157,216],[157,172],red,1.6)+mid(157,148,'1',25,red,700);
  s+=line([346,377],[310,402],green,1.6)+mid(296,414,'2',25,green,700);
  s+=mid(130,460,'1. No first jump',22,red,650);
  s+=mid(363,460,'2. First five jumps',22,green,650);
  return s;
}
function map(){
  const scale=.148,pt=p=>[525+west(p)[0]*scale,61+west(p)[1]*scale];
  let s=mid(752,30,'All 1,426 jumps',25,ink,700)+ruler(801,383,500*scale,500);
  s+='<g transform="translate(525 61) scale('+scale+')">'+
    '<g transform="translate(-.5 -.5)">'+path(outline(2),'none',0,'',apricot)+
    path(outline(1),'none',0,'',pale)+'</g>';
  s+=trace(walk.map(west),'white',27)+trace(walk.map(west),blue,16)+'</g>';
  const a=pt(walk[0]),b=pt(walk[116]),h=pt(walk.at(-1)),c=pt(tip);
  s+=dot(a,8.5,green,'white',1.8)+dot(b,6.5,'white',blue,3)+dot(h,8.5,ink,'white',2);
  s+=line([a[0]+5,a[1]+7],[639,456],green,1.6)+text(645,467,'Start at 2',21,green,'start',650);
  s+=line([b[0]+7,b[1]],[769,425],blue,1.6)+text(778,431,'Jump 116',21,blue,'start',650);
  s+=line([h[0]-6,h[1]-6],[900,50],ink,1.6)+text(894,56,'H',23,ink,'end',700);
  s+=dot(c,6.5,'white',red,3)+line([c[0],c[1]-8],[c[0],238],red,1.7);
  s+=text(514,226,'W',23,red,'start',700);
  return s;
}
write('runner.svg',1000,481,'The first two primes on the list',
  'At left every dot is prime. A closed disk of radius six contains only the first prime.'+
  ' The second is 19 to the right and 13 below it. At right the same walk continues to H'+
  ' in the western window of the enclosure. W is the westernmost green square.',local()+
  line([500,0],[500,480],grid,1.4)+map());

// Units are measured from W. Every cell comes from shape.json.
function six(){
  const step=23,pt=(x,y)=>[236+step*x,258-step*y];
  let s=mid(240,30,'Six to the left',25,ink,700);
  for(let x=-8;x<=8;x++)for(let y=-8;y<=8;y++){
    const [a,b]=pt(x,y),k=colour(advance(tip,x,y));
    s+=box(a-step/2,b-step/2,step-1,step-1,['#F2F5F6',pale,tint][k]);
    if(x*x+y*y<=36){
      assert(k);
      if(x!==-6&&x!==0||y)s+=dot([a,b],2.7,k===2?red:green);
    }
  }
  s+=dot(pt(0,0),6*step,'none',ink,2.3);
  s+=line(pt(0,0),pt(-6,0),ink,3.6);
  s+=dot(pt(-6,0),8.8,red,'white',1.8)+dot(pt(0,0),8.8,green,'white',1.8);
  s+=line([89,251],[65,222],red,1.6)+mid(59,212,'X',24,red,700);
  s+=line([248,252],[431,145],ink,1.4)+mid(449,143,'W',23,green,700);
  s+=mid(238,495,'One landing. Keep X.',22,ink,650);
  return s;
}
function five(){
  const step=21,pt=(x,y)=>[834+step*(x-1),306-step*y];
  let s=mid(750,30,'Five to the left',25,ink,700);
  for(let x=-4;x<=1;x++)for(let y=-6;y<=10;y++){
    const [a,b]=pt(x,y),k=colour(advance(tip,x,y));
    if(x===1&&k===1 || x===-4){
      assert(k===(x===1?1:2));
      s+=box(a-step/2,b-step/2,step-1,step-1,x===1?green:red);
    } else s+=dot([a,b],1.65,grid);
  }
  for (const end of [-3,7]){
    const dy=end<0?-3:3;
    s+=line(pt(1,end),pt(-4,end+dy),ink,2.5)+line(pt(1,end),pt(-4,end),ink,1.6,'4 5');
    for(const z of [pt(1,end),pt(-4,end+dy)])s+=dot(z,3.9,'white',ink,1.8);
  }
  const at=(x,y,t,c,anchor)=>text(pt(x,y)[0],pt(x,y)[1]+7,t,21,c,anchor,650);
  s+=at(2.1,7,'598',green,'start')+at(2.1,-3,'588',green,'start');
  s+=at(-5.1,10,'601',red,'end')+at(-5.1,-6,'585',red,'end');
  s+=at(2.1,2,'11 squares',green,'start')+at(-5.1,2,'17 squares',red,'end');
  for (const y of [8.5,-4.5])s+=at(-5.1,y,'3 more',gray,'end');
  s+=mid(753,495,'Three extra at either end.',22,ink,650);
  return s;
}
assert.equal(norm(advance(tip,-6,0))%5,0);
write('six-left.svg',1000,516,'Why keep a composite landing',
  'At left the six-unit disk about W. Green squares belong to A. Every orange square is in B outside A.'+
  ' At right the next column has 11 green squares. Five units to the left one can also move up or down'+
  ' by three. The 17 required landings are exactly the orange interval.',six()+
  line([500,0],[500,507],grid,1.4)+five());

// In each window the relevant part of a circle is a graph y(x). Sample
// it at a quarter unit. Classify the lattice sites by integer norms.
function band(origin,step,cx,cy,left,right,radius,under){
  const at=(i,j)=>[cx+i*step,cy-j*step];
  const curve=[],top=66,base=353;
  for(let i=left;i<=right;i+=.25){
    const y=Math.sqrt(radius**2-(origin[0]+i)**2)-origin[1];
    const [u,v]=at(i,y);
    curve.push([u,Math.min(base,Math.max(top,Math.round(100*v)/100))]);
  }
  const edge=under?base:top;
  let s=path('M'+curve.join('L')+'L'+[curve.at(-1)[0],edge]+'L'+[curve[0][0],edge]+'Z',
    'none',0,'','#E2F2EC');
  const visible=curve.filter(([,y])=>y>top&&y<base);
  s+=trace(visible,green,2.2);
  for(let i=Math.ceil(left);i<=right;i++)for(let j=-7;j<=5;j++){
    const p=at(i,j);
    if(p[1]>=top+4&&p[1]<=base-4)s+=dot(p,2.1,'#A6BDC0');
  }
  const pt=p=>at(p[0]-origin[0],p[1]-origin[1]);
  const join=(p,q,c=blue,dash='')=>{
    assert(distance(p,q)<=36);
    return line(pt(p),pt(q),c,4.5,dash);
  };
  return {pt,s,join};
}
{
  const [a,b,c]=walk.slice(115,118),d=advance(c,-1,-3),e=advance(c,0,-4);
  const [u,v,h]=walk.slice(-3),f=advance(u,4,0),g=advance(u,9,-3);
  const valid=[a,b,d,e],ends=[f,g,h];
  assert.deepEqual([distance(a,b),distance(b,c),distance(a,c)],[32,20,36]);
  assert.deepEqual(walk.flatMap((p,i)=>i&&i<1426&&distance(walk[i-1],walk[i+1])<=36?[i]:[]),[116]);
  assert([...valid,...ends].every(p=>prime(p)&&colour(p)===1));
  assert(valid.every(p=>66294373**2<=norm(p)&&norm(p)<=66294377**2));
  assert(66294377**2<norm(c)&&norm(c)<66294378**2);
  assert(ends.every(p=>66297530**2<=norm(p)&&norm(p)<=66297536**2));
  assert(norm(u)<66297530**2&&norm(v)<66297530**2&&norm(f)<norm(g)&&norm(g)<norm(h));
  assert.deepEqual([distance(u,f),distance(u,h),distance(u,g)],[16,68,90]);
  const left=band(a,45,104,126,-2,8.5,66294377,true);
  const right=band(u,39,566,166,-1.25,10.75,66297530,false);
  let s=mid(250,32,'Take out one dot',25,ink,700)+mid(750,32,'Stop a jump sooner',25,ink,700);
  s+=line([500,0],[500,405],grid,1.4)+left.s+right.s;
  s+=left.join(d,c,gray)+left.join(e,c,gray)+left.join(a,b)+left.join(b,c)+left.join(a,c,red,'10 9');
  for (const p of valid)s+=dot(left.pt(p),10,green,'white',2.3);
  s+=dot(left.pt(c),10.5,blue,'white',2.4)+dot(left.pt(b),16.8,'none',blue,2.4);
  s+=mid(104,110,'115',23,ink,700)+mid(374,110,'117',23,ink,700)
    +text(254,333,'116',23,ink,'end',700);
  s+=right.join(u,v)+right.join(v,h)+right.join(v,g,gray)+right.join(u,f,red,'10 9');
  for (const p of [u,v])s+=dot(right.pt(p),10,blue,'white',2.3);
  for (const p of ends)s+=dot(right.pt(p),10,p===f?red:green,'white',2.2);
  s+=mid(566,149,'1,424',22,ink,700)+mid(683,310,'1,425',22,ink,700)+mid(722,149,'F',24,red,700);
  s+=mid(878,226,'H',24,ink,700)+mid(950,292,'G',24,ink,700);
  s+=mid(250,394,'Delivery through 66,294,377',22,green,650)
    +mid(750,394,'Finish from 66,297,530',22,green,650);
  write('two-shortcuts.svg',1000,414,'One less jump at either end',
    'Selected primes and two arcs of circles. Left, jump six units directly from 115 to 117.'+
    ' The four green starts all work before delivery reaches 117. Right, from 1,424 jump four'+
    ' units to F instead of going by 1,425 to H or G. All three are in the last six units.',s);
}
