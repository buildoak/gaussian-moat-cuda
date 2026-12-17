// Figure 42. Coordinates on one side, the postman's information on the other.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {ink,green,red,blue,gray,text,mid,box,path,dot,line,write} from './build.mjs';
const {farms,decode,quadrant,lettersOnly}=Function(
  readFileSync(new URL('../evidence/letters/model.js',import.meta.url),'utf8')+
  ';return {farms,decode,quadrant,lettersOnly}')();
const tiles=farms(35,47), letters={};
for (const t of tiles) {
  const id=quadrant.get([t.i,t.j].join());
  if(id)letters[id]=t;
}
const walk=[[15,32],[15,34],[16,35],[18,35],[18,37],[17,38],[17,40],[17,42]];
const inPort=([x,y])=>p=>p.x===x&&p.y===y;
const p=walk[1], groups={}, marks={};
for(const [k,t] of Object.entries(letters)){
  groups[k]=t.points.find(inPort(p)).label;
  marks[k]=decode(t.letter).mark(groups[k]);
}
assert.deepEqual(groups,{A:2,B:2,C:2,D:1});
assert.deepEqual(marks,{A:2,B:1,C:0,D:1});
for(const [k,points] of [['B',walk.slice(0,2)],['D',walk.slice(0,2)],['A',walk.slice(1)]]){
  for(const point of points){
    assert(letters[k].groups[groups[k]-1].some(inPort(point)));
  }
}
for(let i=1;i<walk.length;i++){
  const r=walk[i].reduce((v,x,j)=>v+(x-walk[i-1][j])**2,0);
  assert(r>0 && r<=4);
}
const side=(x,f)=>letters[x].faces[f].findIndex(port=>port.some(inPort(p)))+1;
const seams=[['A',2,'C',3,1],['C',0,'D',1,2],['A',0,'B',1,1],['D',3,'B',2,1]];
for(const [a,i,b,j,n] of seams){
  assert.equal(side(a,i),n);
  assert.equal(side(b,j),n);
}
for(const [set,others,yes] of [['AB',false,true],['ACD',false,true],
                              ['BCD',true,false],['AD',true,false],['AC',true,false]]){
  assert.equal(lettersOnly({tiles},set,others).found,yes);
}

const xy=([x,y])=>[211+(x-15)*33,304-(y-35)*33];
const rule='#CFDADD', paper='#F2F6F6', white='#fff';
let s=mid(228,30,'One walk of seven jumps',25,ink,700)+mid(742,30,'Four copies of the same prime',25,ink,700);
s+=line([467,6],[467,479],rule);
s+=box(145,238,132,132,'#D8EEE8');
for(let x=10;x<=21;x++) for(let y=31;y<=42;y++) {
  if ((y===32||y===34)&&x>=12&&x<=14 || y===42&&x>=18&&x<=20)continue;
  if ((y===38||y===33||y===32)&&(x===10||x===11||x===20||x===21))continue;
  s+=dot(xy([x,y]),2.2,'#ADBFC6');
}
s+=line([211,51],[211,445],gray,2,'7 5')+line([23,304],[426,304],gray,2,'7 5');
for(const [key,x,y] of [['A',400,209],['B',400,384],['C',60,209],['D',60,384]]){
  s+=mid(x,y,key,29,gray,700);
}
s+=path('M'+walk.map(xy).join(' L'),ink,5);
walk.forEach((q,i)=>{
  const c=i===0?green:i===1?blue:i===7?red:ink;
  s+=dot(xy(q),[0,1,7].includes(i)?10:7,c,white,2);
});
s+=text(295,80,'(17, 42)',22,red,'start',700)+text(192,410,'(15, 32)',22,green,'end',700);
s+=text(192,344,'(15, 34)',22,blue,'end',700);
s+=mid(229,475,'In green, the overlap of all four halos.',21,green);
const X=[585,898],Y=[130,360];
for (const [k,t] of Object.entries(letters)) {
  const x=X[t.i-2], y=Y[7-t.j], m=marks[k];
  const tone=[gray,green,red][m];
  s+=box(x-90,y-65,180,130,[paper,'#E2F3EF','#F9EBE4'][m]);
  s+=mid(x,y-27,k+'   ('+t.i+', '+t.j+')',23,ink,700);
  s+=mid(x,y+7,'group '+groups[k],22,ink);
  s+=mid(x,y+42,['neither','inner','outer'][m],22,tone,700);
}
for(const [a,i,b,j,n] of seams){
  const c=a==='D'?gray:ink,h=i>1;
  const x=h?741.5:X[letters[a].i-2],y=h?Y[7-letters[a].j]:245;
  const l=h?[675,y]:[x,195],r=h?[808,y]:[x,295];
  s+=line(l,r,c,3)+dot(l,5,c)+dot(r,5,c);
  s+=h?mid(x,y-12,'port '+n,20,c,700):text(x+15,y+7,'port '+n,20,c,'start',700);
}
s+=mid(741,475,'The letters have no diagonal join.',21,ink,700);
write('latch.svg',1000,494,'Two letters or three',
  'All four halos contain the prime (15,34). Join B to A at port one. Or join D to C at port two, then C to A at port one. The reader can do neither with A and D alone.',s);
