// The fastest ways between the two fixed appointments in Appendix F.
import assert from 'node:assert/strict';
import {ink,gray,green,blue,red,text,mid,line,dot,box,write} from './build.mjs';
import {Z,Q,U,V} from '../evidence/columns/lines.mjs';
import {data,experiment} from '../evidence/columns/reunion.mjs';

const A=data.old[0][0], B=data.old.at(-1)[0], D=data.now[30][0];
const xy=([x,t])=>[78+4*(x-420),537-4*(t-405)];
const pale='#DAE4E8';
const strokes=new Map(),points=new Map();
const put=(m,p,c)=>m.set(String(p),[p,m.has(String(p))?red:c]);
for(const [layers,c] of [[data.old,blue],[data.now,green]]){
  layers.forEach((row,k)=>{
    for(const p of row){
      put(points,p,c);
      if(k)for(const q of layers[k-1])
        if((p[0]-q[0])**2+(p[1]-q[1])**2<=40)put(strokes,[q,p],c);
    }
  });
}
assert.equal(points.size,115);
const shared=[...strokes.values()].filter(([,c])=>c===red);
assert.deepEqual(shared[0][0][0],D);
assert.deepEqual(shared.at(-1)[0][1],B);

let s='';
for(const y of [405,428,451,478,505,533]){
  const v=xy([0,y])[1];
  s+=text(56,v+7,y,19,gray,'end')+line([69,v],[432,v],pale,1.3,'3 6');
}
for(const x of [426,450,475,497]){
  const u=xy([x,405])[0];
  s+=line([u,20],[u,545],pale,1.2,'3 6')+mid(u,568,x,19,gray);
}
for(const [[p,q],c] of strokes.values())s+=line(xy(p),xy(q),c,c===red?2.9:2.1);
for(const [p,c] of points.values())s+=dot(xy(p),3.15,c,'white',.7);
for(const [p,label,dx,dy,c] of [[A,'A',15,8,ink],[B,'B',-22,8,ink],[Z,'Z',16,12,blue],
   [Q,'Q',-20,4,blue],[U,'U',17,16,green],[V,'V',17,-2,green],[D,'D',16,-2,red]]){
  const [u,v]=xy(p);
  s+=dot([u,v],5.6,c,'white',1.2)+mid(u+dx,v+dy,label,22,c,700);
}
s+=line([460,17],[460,564],pale,2);
const left=490;
s+=text(left,36,'How soon can we meet again?',27,ink,'start',700);
s+=text(left,80,'I erase Z. You would like to keep as much',21);
s+=text(left,109,'of the end of your walk as you can.',21);
for(const [y,c,name,total,num] of [[163,blue,'Through Z','77,568 walks','34 jumps'],
                                   [211,green,'Without Z','3,200 walks','42 jumps']]){
  s+=line([left,y-7],[left+20,y-7],c,3)+dot([left+10,y-7],4,c);
  s+=text(left+33,y,name,21,c,'start',700)+text(793,y,total,21,ink,'end')+text(924,y,num,21,ink,'end');
}
s+=box(480,247,454,131,'#FCF2EA');
s+=text(504,282,'D',26,red,'start',700)+text(537,282,'The first possible meeting',23,ink,'start',700);
s+=text(504,321,'22 jumps to get here on the old walk.',21);
s+=text(504,354,'30 on the new one. 12 left for both.',21);
s+=text(left,421,'How often does the old walk visit D?',22,ink,'start',700);
const {get}=experiment(data);
let ways=0;
for(let i=1;i<=77568;i++){
  const {old,j}=get(i);
  assert.equal(String(old[22])===String(D),j===22);
  ways+=Number(j===22);
}
assert.equal(ways*101,77568);
s+=text(left,458,'Each square stands for 768 old walks.',21);
for(let i=0;i<100;i++)s+=box(left+i%20*15,486+15*Math.floor(i/20),11,11,'#A4BCD4');
s+=box(809,516,11,11,red)+text(835,529,'1 in 101',23,red,'start',700);
write('reunion.svg',950,578,'How soon can we meet again?',
 'All the shortest walks from A to B. Blue via Z, green via U and V. The red upper branch from D to B can be used in either drawing. Every fastest walk without Z uses it. Only 768 out of 77,568 fastest walks through Z reach D.',s);
