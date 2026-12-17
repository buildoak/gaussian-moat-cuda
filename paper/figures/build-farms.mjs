// From the saved sequence of prime jumps. See verification/direct-annulus/change_farms.py.
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {ink,green,blue,red,gray,text,mid,path,dot,line,box,write} from './build.mjs';

const raw=readFileSync(new URL('../../verification/direct-annulus/evidence/two-crossings.steps.gz',
                                import.meta.url));
assert.equal(createHash('sha256').update(raw).digest('hex'),
             '61833307f673cc157f240274be63ca5b5039d29e79a4f214db8d799b2afd2a59');
const c=453571247, start=724774495;
const fence=c-.5, points=[[c+69,start]], visits=[], jumps=[];
for (const step of gunzipSync(raw)) {
  const [x,y]=points.at(-1);
  const a=Math.floor(step/13)-6, b=step%13-6;
  assert(a*a+b*b>0&&a*a+b*b<=40);
  if ((x<c)!==(x+a<c)) jumps.push(points.length);
  if(x+a<c) visits.push(points.length);
  points.push([x+a,y+b]);
}
assert.deepEqual(jumps,[25789,132077]);
assert.equal(visits.length,106288);
assert.equal(points.length,170699);
assert.deepEqual(points.at(-1),[453587839,724926140]);

const rule='#ccd9df', pale='#ecf1f5', cool='#edf3fa', mint='#e7f5f0';
const f=n=>Number(n.toFixed(2));
const map=([x,y])=>[f(185+(x-fence)*.00272),f(497-(y-start)*.00272)];
function route(i,j,col){
  // Bound the drawing size. As soon as we move 0.8 screen units, retain a vertex.
  const p=[map(points[i])];
  for(let k=i+1;k<j;k++){
    const q=map(points[k]),[x,y]=p.at(-1);
    if((x-q[0])**2+(y-q[1])**2>=.8**2)p.push(q);
  }
  return path('M'+[...p,map(points[j])].join(' '),col,2.3);
}
let s=mid(168,28,'Read the walk upwards',23,ink,700);
s+=box(8,48,177,475,cool)+box(185,48,144,475,mint);
s+=line([185,48],[185,523],ink,1.9,'5 6');
s+=mid(73,78,'47',22,blue,700)+mid(300,78,'48',22,green,700);
s+=route(0,jumps[0]-1,green)+route(jumps[0],jumps[1]-1,blue);
s+=route(jumps[1],points.length-1,green);
for(const i of [0,points.length-1])s+=dot(map(points[i]),6,ink,'white',2);
s+=text(164,504,'Start',19,ink,'end',700)+text(238,91,'End',19,ink,'start',700);
s+=line([30,459],[98,459],gray,1.8);
for(const x of [30,98])s+=line([x,454],[x,464],gray,1.8);
s+=mid(64,485,'25,000',18,gray);
s+=mid(168,552,'Fence at column 453,571,247',19,ink,600);

function detail(i,y,label,side){
  const [x0,y0]=points[i-1], [x1,y1]=points[i], a=x1-x0,b=y1-y0;
  const up=y<240;
  const edge=562,grid=19,center=y+(up?12:13);
  // Both endpoints lie on opposite sides, with the origin column at c.
  const xy=([x,v])=>[edge+(x-fence)*grid,center-(v-y0)*grid];
  const col=x=>x<c?blue:green;
  const [xm,ym]=map(points[i]);
  s+=dot([xm,ym],6,red,'white',2)+dot([xm,ym],10,'none',red,1.8);
  s+=path('M'+(xm+10)+' '+(ym+(up?4:-4))+' l28 '+(up?24:-18)+' H343 L390 '+(center-3),red,1.65,'4 5');
  s+=text(394,y-(up?83:75),label,23,ink,'start',700);
  s+=box(edge-8*grid,center-3.5*grid,8*grid,7*grid,cool);
  s+=box(edge,center-3.5*grid,8*grid,7*grid,mint);
  for(let x=0;x<=16;x++)s+=line([edge+(x-8)*grid,center-3.5*grid],
                                 [edge+(x-8)*grid,center+3.5*grid],'white',1.4);
  for(let j=0;j<=7;j++)s+=line([edge-8*grid,center+(j-3.5)*grid],
                                [edge+8*grid,center+(j-3.5)*grid],'white',1.4);
  s+=line([edge,center-3.5*grid],[edge,center+3.5*grid],ink,2,'5 5');
  const p=xy(points[i-1]),q=xy(points[i]);
  s+=line(p,q,red,4.3);
  const n=Math.sqrt(a*a+b*b),dx=a/n,dy=-b/n;
  const tip=[q[0]-12*dx,q[1]-12*dy];
  for(const t of [-1,1]) s+=line(tip,[tip[0]-11*dx-6*dy*t,tip[1]-11*dy+6*dx*t],red,3.7);
  s+=dot(p,7,'white',col(x0),3)+dot(q,8,col(x1),'white',2);
  s+=mid(p[0],p[1]-20,'From',18,col(x0),700);
  s+=mid(q[0]+(up?31:-30),q[1]+7,'To',18,col(x1),700);
  for(const k of [-6,-3,0,3,6])s+=mid(edge+(k+.5)*grid,center+89,String(k).replace('-','−'),18,gray);
  s+=text(743,y-18,side,24,ink,'start',700);
  s+=text(743,y+18,(a>0?a+' right':-a+' left')+', '+(-b)+' down',21,ink);
  s+=text(743,y+57,'Length squared   '+(a*a+b*b),19,red,'start',600);
}
detail(jumps[1],117,'Jump 132,077','Back to 48');
detail(jumps[0],412,'Jump 25,789','Into 47');
s+=box(391,235,589,72,pale);
s+=mid(685,266,'106,288 landings on the left',23,blue,700);
s+=mid(685,293,'Both ends of the walk are on the right.',19,ink);
s+=mid(683,552,'Column 0 is the first one on the right of the fence.',18,gray);
write('farms.svg',996,568,'Two jumps over a fence',
      'The walk starts and ends in piece 48. It visits piece 47 in between. The two details show the exact columns of each crossing, relative to the first column of piece 48.',s);
