// Three linear scales. Subtract close distances by rationalising the difference.
import assert from 'node:assert/strict';
import {ink,green,blue,red,gray,mid,text,dot,line,box,path,write} from './build.mjs';

const R=66869534, lo=45349664**2+49142065**2, hi=39436262**2+53289077**2;
assert.equal(R*R-lo,35);
assert.equal(hi,4394944488044573);
const min=35/(R+Math.sqrt(lo));
const max=((R+6)**2-hi)/(R+6+Math.sqrt(hi));
assert(1/4e6 < min && min < 1/3e6);
assert(575162.500<max && max<575162.501);
// Test the signs in integers as well.
function ok(n,d){
  const a=BigInt(R)*d-n;
  return a*a<=BigInt(lo)*d*d && (a+6n*d)**2n>=BigInt(hi)*d*d;
}
assert(!ok(1n,4000000n) && ok(1n,3000000n));
assert(ok(575162500n,1000n) && !ok(575162501n,1000n));
const mist='#dff2eb',border='#bcced4',sand='#f9eae2';
const section=(x,y,str,end=20)=>text(x,y,str,end,ink,'start',700);
let s=section(36,30,'I have fixed the outer circle. How wide a ring can I cross?',24);
const L=49,Rt=949,Y=84,axis=f=>L+(Rt-L)*f/600000;
const a=axis(min),b=axis(max);
s+=line([L,Y],[Rt,Y],red,6)+line([a,Y],[b,Y],green,8);
for(let w=0;w<=600000;w+=100000){
  const x=axis(w);
  s+=line([x,Y+8],[x,Y+15],gray,1.8)+mid(x,125,w.toLocaleString('en-US'),18,gray);
}
s+=mid(485,71,'A crossing',21,green,700)+dot([a,Y],8.5,green,'white',1.6)+dot([b,Y],8.5,green,'white',1.6);
s+=path('M49 132 V153 H237 V168',border,2,'5 5')+path('M'+b+' 132 V153 H754 V168',border,2,'5 5');
s+=line([500,172],[500,387],border,1.6);
for(const [left,limit,header,scale,start,step,ticks] of [
  [true,min*1e6,'Do we have a prime?','Millionths of one unit',.24,.01,['0.24','0.25','0.26','0.27','0.28','0.29']],
  [false,max-575162,'Can we get to the rim?','Units beyond 575,162',.498,.001,['.498','.499','.500','.501','.502','.503']]
]){
  const x=left?51:557,y=305,d=393,centre=x+d/2,u=x+d*(limit-start)/(5*step);
  assert(x<u&&u<x+d);
  s+=mid(centre,197,header,23,ink,700)+mid(centre,227,scale,18,gray);
  s+=box(x,280,u-x,25,left?sand:mist)+box(u,280,x+d-u,25,left?mist:sand);
  s+=line([x,y],[u,y],left?red:green,4)+line([u,y],[x+d,y],left?green:red,4);
  s+=mid((x+u)/2,273,left?'Empty':'Yes',20,left?red:green,700);
  s+=mid((x+d+u)/2,273,left?'Yes':'No',20,left?green:red,700);
  s+=dot([u,y],7.5,green,'white',1.3);
  for(const [i,lab] of ticks.entries()){
    const tc=x+d*i/5;
    s+=line([tc,y+5],[tc,y+12],gray,1.5)+mid(tc,341,lab,18,ink);
  }
  const digits=(Math.floor(limit*1e8)/1e8).toFixed(8);
  s+=mid(centre,381,(left?'Minimum   ':'Maximum   ')+digits+'…',20,blue,650);
}
write('rim.svg',1000,396,'Two limits on the width of a crossing',
  'The outer radius is 66,869,534. Each end of the interval is included. The left enlargement asks when the first prime fits. The right asks when we lose the last possible start.',s);
