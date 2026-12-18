// Use exactly the transitions on the shortest routes, except for the
// dashed triangle of candidate jumps around the rejected landing.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {ink,green,blue,red,gray,text,mid,box,dot,line,path,write} from './build.mjs';

const bytes=readFileSync(new URL('../../verification/origin-walk/bypass.json',import.meta.url));
assert.equal(createHash('sha256').update(bytes).digest('hex'),'545cc92129bc21755cc2d595c215e962f7374f9873353d6d568e4ee41135ebbe');
const {start,rejected,meeting,xy,links,layer,ends,split,limit,per_end}=JSON.parse(bytes);
const sub=([x,y],[a,b])=>[x-a,y-b];
const n=([x,y])=>x*x+y*y;
const S=xy[0],X=sub(rejected,start),A=xy.at(-2),B=xy.at(-1),M=sub(meeting,start);
assert.deepEqual([S,X,A,B,M],[[0,0],[1,3],[-3,7],[-2,6],[167,41]]);
assert.deepEqual(ends.map(p=>sub(p,start)),[A,B]);
assert.deepEqual([S,A,B].map(p=>n(sub(p,X))),[10,32,18]);
assert.equal(n(rejected),8709317*52255897);
assert.equal(xy.length,179);
let ways=xy.map(()=>0);ways[0]=1;
for(const [i,p] of xy.entries()){
  assert(ways[i]>0);
  const next=xy.flatMap((q,j)=>layer[j]===layer[i]+1&&n(sub(p,q))<=36?[j]:[]);
  assert.deepEqual(links[i],next);
  for(const j of next) ways[j]+=ways[i];
}
assert.equal(split,56);assert.equal(limit,123);
assert.equal(ways[layer.indexOf(split)],109200);
assert.deepEqual(ways.slice(-2),[per_end,per_end]);
assert.equal(per_end,109200*38880);

const grid=([x,y])=>[112+17*x,267-17*y];
const map=([x,y])=>[307+2.64*x,361-2.64*y];
const c=level=>level<split?green:blue;
const dull='#cfdbde';
let body=mid(126,24,'Two jumps?',22,ink,700)+mid(532,24,'123 jumps',22,ink,700);
body+=line([255,4],[255,393],dull,1);
for(let i=-5;i<=6;i++)body+=line(grid([i,-5]),grid([i,12]),'#e6ecef',1);
for(let j=-5;j<=12;j++)body+=line(grid([-5,j]),grid([6,j]),'#e6ecef',1);
body+=line(grid(S),grid(xy[1]),green,3);
for(const p of [A,B])body+=line(grid(xy.at(-3)),grid(p),blue,3);
for(const p of [S,A,B])body+=line(grid(p),grid(X),red,2.3,'5 4');
for(const [p,color] of [[S,green],[xy[1],green],[xy.at(-3),blue],[A,blue],[B,blue]])body+=dot(grid(p),6.5,color,'white',1.5);
const cross=([x,y],k,w)=>line([x-k,y-k],[x+k,y+k],red,w)+line([x-k,y+k],[x+k,y-k],red,w);
body+=dot(grid(X),10,'white')+cross(grid(X),6.6,3.8);
body+=text(91,275,'S',19,green,'end',700)+text(146,224,'X',19,red,'start',700);
body+=text(47,143,'A',19,blue,'end',700)+text(64,186,'B',19,blue,'end',700);
body+=mid(126,385,'Squares of side one',16,gray);
for(const [i,targets] of links.entries()){
  for(const j of targets)body+=line(map(xy[i]),map(xy[j]),c(layer[i]),1.65);
}
for(const [i,p] of xy.entries())body+=dot(map(p),2.45,c(layer[i]));
const q=map(M);
body+=dot(q,6.8,ink,'white',1.4)+text(q[0]+13,q[1]+6,'M',20,ink,'start',700);
body+=dot(map(S),4.6,green)+text(281,371,'S',17,green,'start',700);
body+=line([318,335],[348,303],blue,1.25)+text(352,302,'A or B',17,blue,'start',600);
body+=mid(571,208,'38,880 ways from M',18,blue,700)+mid(571,230,'67 jumps to either finish',16,ink);
body+=mid(571,281,'109,200 ways to M',18,green,700)+mid(571,303,'56 jumps from S',16,ink);
body+=line([295,67],[361,67],gray,1.5)+line([295,63],[295,71],gray,1.5)+line([361,63],[361,71],gray,1.5);
body+=text(374,73,'25 units',16,gray);
body+=box(293,327,32,45,'none').replace('/>',' stroke="'+red+'" stroke-width="1.1" stroke-dasharray="3 3"/>');
write('bypass.svg',812,399,'Keep the takeoff. Keep the destination.',
  'The orange cross X is a composite. S has to leave to the right and down. All shortest routes to either A or B visit M after 56 jumps. The two halves can be chosen independently.',body);
