// One scale for the octant, a second for the six jumps, a third for the island.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,blue,gray,text,mid,dot,path,line,box,write} from './build.mjs';

const data=name=>readFileSync(new URL('../../verification/island/'+name+'.txt',import.meta.url),
  'utf8').trim().split('\n').map(row=>row.split(' ').map(Number));
const [a,b,c,d]=data('neighbours'), out=data('from-tip'), road=data('to-c'), east=data('to-seed');
const n=([x,y])=>x*x+y*y;
const dist=(p,q)=>n([p[0]-q[0],p[1]-q[1]]);
const six=[a,out[415],...out.slice(417)];
assert.deepEqual([six.length,road.length,east.length],[7,6752,3424]);
assert.deepEqual([out[416],six.at(-1),road[0],road.at(-1),east[0],east.at(-1)],
                 [a,d,b,c,b,[40589,66869520]]);
for(const points of [six,road,east]){
  for(let i=1;i<points.length;i++) assert(dist(points[i-1],points[i])<=36);
}
assert.deepEqual(road.slice(0,195),east.slice(0,195));
for(const [p,q] of [[a,b],[c,d]]){
  assert(Number.isSafeInteger(n(p)) && n(q)-n(p)===4);
  assert(n(p)>(2*1e8/3)**2 && dist(p,q)>34000000**2);
}
const poly=points=>'M'+points.map(p=>p.map(z=>z.toFixed(2)).join(' ')).join(' L');
const rim='#c3d0d4',sea='#f1f6fb',land='#edf7f4',ochre='#91431d';
const mark=(p,letter,dx,dy,col,side='middle')=>
  dot(p,7.8,col,'white',1.7)+text(p[0]+dx,p[1]+dy,letter,22,col,side,700);
const bar=(x,y,len,s)=>line([x,y],[x+len,y],ink,2)
  +[x,x+len].map(t=>line([t,y-5],[t,y+5],ink,2)).join('')
  +mid(x+len/2,y-11,s,18,ink,550);
const big=([x,y])=>[44+x/335000,236-y/335000];
const small=([x,y])=>[45+10.6*(x-a[0]),421-10.6*(y-a[1])];
const local=([x,y])=>[352+(x-24000)*.036,431-(y-66869000)*.036];
let s='';
const left=big(b),right=big(a);
s+=path('M44 36.39 A199.61 199.61 0 0 1 185.15 94.85',rim,2.8);
s+=path(poly([left,big([0,0]),right]),gray,1.5,'6 4');
s+=line(left,right,ochre,2.7);
s+=mark(left,'B, C',0,-15,blue)+mark(right,'A, D',27,29,green);
s+=dot(big([0,0]),4,ink)+text(55,242,'0',18,ink);
s+=text(177,140,'More than',19,ochre,'start',500)
  +text(177,166,'34 million',22,ochre,'start',700)+text(177,190,'units apart',19,ochre);
s+=path('M169 145 L125 116 L95 50',ochre,1.4);
s+=line([315,2],[315,251],rim,1.5);
s+=mid(668,30,'In order of distance from zero',24,ink,700);
s+=mid(668,61,'Each pair differs by less than 0.00000003 in radius.',19,ink);
for(const [x,lbl,col,suffix] of [[403,'A',green,'853'],[580,'B',blue,'857'],[754,'C',blue,'957'],[931,'D',green,'961']]){
  s+=box(x-52,95,104,116,col===blue?sea:land)+mid(x,128,lbl,26,col,700)
    +mid(x,160,col===green?'Reached':'Island',18,col,650)+mid(x,194,'…'+suffix,21,ink,600);
}
for (const x of [491.5,842.5]){
  s+=line([x-32,119],[x+32,119],gray,1.5)+mid(x,153,'+4',22,ink,650);
}
s+=mid(667,135,'· · ·',28,gray,600)+mid(667,243,'Last three digits of the squared distance',18,gray);
s+=line([8,266],[998,266],rim,1.5)+line([315,281],[315,501],rim,1.5);
s+=mid(156,302,'Six jumps',22,green,700);
s+=path(poly(six.map(small)),green,2.3);
for(const p of six.slice(1,-1))s+=dot(small(p),5,green,'white',1.2);
s+=mark(small(a),'A',0,-16,green)+mark(small(d),'D',0,-16,green);
s+=bar(174,482,10.6*10,'10 units');
s+=mid(659,302,'6,751 jumps from B to C',22,blue,700);
s+=path(poly(east.slice(194).map(local)),gray,1.6);
s+=path(poly(road.map(local)),blue,1.9);
s+=mark(local(b),'B',0,35,blue)+mark(local(c),'C',-5,37,blue);
s+=path('M948 403 L961 381 L961 360',gray,1.4);
s+=mark(local(east.at(-1)),'First prime of §6.8',19,-62,gray,'end');
s+=bar(810,492,4000*.036,'4,000 units');
write('adjacent.svg',1006,507,'Two pairs of neighbours in radial order',
  'Top left, all four positions on the same scale. Top right, the two pairs in radial order with a gap between them. Below, magnified separately, a six-jump route in the component of the origin and two walks on the island.',s);
