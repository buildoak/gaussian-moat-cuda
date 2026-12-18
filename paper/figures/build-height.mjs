// Figure 59. Closed grid squares count both ends of a whole number of steps.
import assert from 'node:assert/strict';
import {ink,green,red,gray,text,mid,path,dot,box,line,write} from './build.mjs';

const W=12,S=5,m=41,n=29,r=m*S,R=r+W,i=n-1;
const a=i*S,b=a+S,q=Math.floor(W*Math.SQRT2/S),cap=q+3;
const inside=(x,y) => x<=y && x*x+y*y>=r*r && x*x+y*y<=R*R;
const points=[], rows=new Map();
for(let x=a;x<=b;x++)for(let y=0;y<=R;y++)if(inside(x,y)){
  points.push([x,y]);
  for(const j of new Set([Math.floor(y/S),Math.floor((y-1)/S)])) {
    if(!rows.has(j))rows.set(j,[]);
    rows.get(j).push([x,y]);
  }
}
const ids=[...rows.keys()].sort((l,r)=>r-l);
assert.equal(m*m+1,2*n*n);
assert.deepEqual(ids,[33,32,31,30,29,28]);
assert.deepEqual(ids.map(j=>rows.get(j).length),[1,25,36,36,21,1]);
assert.deepEqual(rows.get(28),[[145,145]]);
assert.deepEqual(rows.get(33),[[140,165]]);
assert.equal(ids.length,cap);
assert.equal(Math.min(...points.map(p=>p[1])),145);
assert.equal(Math.max(...points.map(p=>p[1])),165);

const hair='#C3D1D9', mint='#CCEBE3', aqua='#E9F7F4';
const head=(x,t)=>text(x,28,t,21,ink,'start',700);
let out=head(13,'One column of the octant')+head(359,'Column 28')+head(665,'Row')+head(744,'Lattice points');
// Full octant at true scale with a locator on the selected column.
const scale=1.39,ox=32,oy=367;
const g=(x,y)=>[ox+x*scale,oy-y*scale];
const start=t=>g(0,t),end=t=>g(t/Math.SQRT2,t/Math.SQRT2);
const arc=(t,d)=>' A '+[t*scale,t*scale,0,0,d].join(' ')+' '+(d?end(t):start(t));
out+=path('M '+start(R)+arc(R,1)+' L '+end(r)+arc(r,0)+' Z',green,2,'',mint);
out+=line(g(0,0),start(r),gray,1.7)+line(g(0,0),end(r),gray,1.7);
for(const j of ids) {
  const p=g(a,(j+1)*S);
  out+=box(...p,S*scale,S*scale,'#FADCCB');
  out+=path('M '+p+' h '+S*scale+' v '+S*scale+' h -'+S*scale+' Z',red,1.3);
}
out+=dot(g(0,0),4,ink)+text(45,368,'0',19);
out+=text(50,182,'r = 205',21,ink,'start',700)+text(50,211,'R = 217',21,ink,'start',700);
out+=text(263,86,'S = 5',20,red,'middle',700);
out+=path('M 263 96 V 118 L '+g(b,168),red,2);
out+=text(190,255,'x = y',18,gray);
out+=line([13,398],[317,398],hair,1.5);
out+=text(14,431,'A 12-unit ring, cut into',21)+text(14,460,'squares of side 5.',21);
out+=line([335,11],[335,471],hair,1.3);

// All lattice sites between the two closed vertical faces. Ghost points in
// adjacent columns give the true slopes of the circular and diagonal cuts.
const k=13, H=438, L=466;
const pt=(x,y)=>[L+k*(x-a),H-k*(y-140)];
const curve=(x,t)=>pt(x,Math.sqrt(t*t-x*x));
const c1=134,c2=151,top=170, bot=140, t=r/Math.SQRT2;
const cut=R/Math.SQRT2, edge=Math.sqrt(R*R-top*top);
const startX=Math.max(edge,c1);
const ringPath='M '+curve(startX,R)+' A '+(R*k)+' '+(R*k)+' 0 0 1 '+curve(c2,R)+
  ' L '+pt(c2,c2)+' L '+pt(t,t)+' A '+(r*k)+' '+(r*k)+' 0 0 0 '+curve(c1,r)+
  ' L '+pt(c1,top)+' Z';
assert(c2<=cut && edge<c2);
out+=path(ringPath,'none',0,'',aqua);
out+=path('M '+curve(startX,R)+' A '+(R*k)+' '+(R*k)+' 0 0 1 '+curve(c2,R),green,2);
out+=path('M '+curve(c1,r)+' A '+(r*k)+' '+(r*k)+' 0 0 1 '+pt(t,t),green,2);
out+=line(pt(140,140),pt(c2,c2),gray,1.8,'5 5');
out+=path('M '+pt(a,bot)+' V '+pt(a,top)[1]+' H '+pt(b,top)[0]+' V '+pt(b,bot)[1]+' Z',ink,2);
for(let y=bot;y<=top;y+=S){
  const yy=pt(a,y)[1];
  out+=line([386,yy],[610,yy],hair,1)+line(pt(a,y),pt(b,y),ink,1.8);
  out+=text(380,yy+6,y,17,gray,'end');
}
for(let x=c1+1;x<c2;x++)for(let y=bot;y<=top;y++){
  const here=x>=a&&x<=b;
  if(inside(x,y)){
    out+=dot(pt(x,y),here?3.6:1.9,here?green:'#99BBB2',here?'white':'none',.9);
  } else if(here && y%5 && x!==a && x!==b) out+=dot(pt(x,y),1.6,hair);
}
out+=mid(L,465,'140',18,ink,700)+mid(pt(b,0)[0],465,'145',18,ink,700);
out+=text(563,465,'x',18,gray);
for(const j of ids){
  const y=pt(a,(j+.5)*S)[1];
  const n=rows.get(j).length,c=n===1?red:ink;
  out+=line([644,y-32.5],[921,y-32.5],hair,1.5);
  out+=mid(685,y+7,j,22,c,700)+mid(767,y+7,n,22,c,700);
  out+=box(803,y-7,n*3.15,14,n===1?red:green);
}
out+=line([644,438],[921,438],hair,1.5);
out+=mid(782,467,'Count both edges.',19,ink,700);
for(const [j,label,side] of [[33,'Q',1],[28,'P',-1]]){
  const [[x,y]]=rows.get(j),p=pt(x,y);
  out+=dot(p,8,red,'white',2)+dot(p,10,'none',red,1.6);
  const dx=side*35;
  out+=line([p[0]+side*8,p[1]-side*8],[p[0]+dx*.6,p[1]-side*28],red,2.5);
  out+=dot([p[0]+dx,p[1]-side*28],13,'white')+mid(p[0]+dx,p[1]-side*28+6,label,21,red,700);
}
write('height.svg',940,480,'A tower which needs both corner points',
  'Column 28 has six active tiles. Its lowest and highest tiles meet the lattice annulus only at P and Q. Each intervening tile has at least 21 lattice points. Green dots show membership, irrespective of primality.',out);
console.log('Column',i,'has',points.length,'sites and',rows.size,'closed rows.');
