// Figure 49. Use only the 120 walks and the local exclusion from check.py.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';

const survey = new URL('../evidence/release/thirty/dots.json',import.meta.url);
const {letters,layers,edges,traps,walks,start,goal}=JSON.parse(readFileSync(survey));
const X=layers[9][0], Y=layers[15][0], strip=letters;
const K=36, W=1024, H=974;
const ink='#163441',teal='#006857',blue='#224d96',rust='#ae3419',slate='#49636e',
      pale='#f2f6f7',paper='#fff',gold='#8f5204';
const tag=p=>p.join(',');
const same=(p,q)=>tag(p)===tag(q);
const close=([x,y],[a,b])=>(x-a)**2+(y-b)**2 <= K;
const names=new Map(Object.entries(letters).map(([k,p])=>[tag(p),k]));
const col=k=>k==='I'?gold:'ADE'.includes(k)?teal:blue;
const out=[];
const add=s=>out.push(s);
function path(pts,c=ink,w=3,dash='') {
  add('<polyline points="'+pts.map(tag).join(' ')+'" fill="none" stroke="'+c+
      '" stroke-width="'+w+'"'+(dash?' stroke-dasharray="'+dash+'"':'')+'/>');
}
function mark([x,y],r,fill=ink,edge=paper,w=2) {
  add('<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+fill+'" stroke="'+edge+'" stroke-width="'+w+'"/>');
}
function text(x,y,s,c=ink,px=21,wt=500,align='start'){
  add('<text x="'+x+'" y="'+y+'" text-anchor="'+align+'" fill="'+c+'" font-size="'+px+
      '" font-weight="'+wt+'">'+s+'</text>');
}
function rect(x,y,w,h,fill=pale){
  add('<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" fill="'+fill+'"/>');
}
function label(spot,s,c=ink,r=17){
  mark(spot,r,c,paper,2.4);
  text(spot[0],spot[1]+7.3,s,paper,21,700,'middle');
}
function cross(x,y){
  for(const d of [-1,1])path([[x-7,y-d*7],[x+7,y+d*7]],paper,3.4);
}
function line(a,b,c,d,color=slate,w=2,dash=''){path([[a,b],[c,d]],color,w,dash);}
function key(x,y,color,w=66) {
  line(x,y-7,x+w,y-7,color,3);
  line(x,y-13,x,y-1,color);
  line(x+w,y-13,x+w,y-1,color);
  text(x+w+12,y,'6',color,19,700);
}
assert.equal(walks.length,120);
assert.equal(edges.length,46);
assert.deepEqual([X,Y],[[-13,62],[12,67]]);
const left=([x,y])=>[270+x*10,486-(y-38)*10];
const right=([x,y])=>[695+x*11,494-(y-47)*11];

rect(0,0,W,H,paper);
text(8,31,'One of 120 shortest walks',ink,27,700);
text(537,31,'Erase A and B',ink,27,700);
text(8,63,'Both farms. The fence runs up the blue strip.',slate,20);
text(537,63,'Start at the finish. Try to get out.',slate,20);
rect(4,81,487,426,'#f8f9f7');
rect(533,81,487,426,'#f8f9f7');
for(const [x,d] of [[270,60],[695,66]]) {
  rect(x-d,81,2*d,426,'#e0edf5');
  line(x,81,x,507,'#8aa6b8',1.6,'6 5');
}
const trail=walks.find(t=>t.some(p=>same(p,letters.I))&&t.some(p=>same(p,letters.D)));
assert(trail&&trail.length===20);
for(const [a,b] of edges)path([left(a),left(b)],'#8dabb1',2.3);
for(const p of layers.flat())mark(left(p),5.5,'#8dabb1',paper,1);
path(trail.map(left),teal,4.4);
for(const p of trail)mark(left(p),6,teal,paper,1.4);
for(const [p,k] of [[X,'X'],[Y,'Y']]) label(left(p),k,ink,14);
for(const [p,k,dx,dy] of [[letters.I,'I',-16,-15],[letters.A,'A',14,-13],[letters.D,'D',19,-5]]) {
  const [x,y]=left(p);
  mark([x,y],8,col(k));
  text(x+dx,y+dy,k,col(k),22,700,'middle');
}
mark(left(start),11,ink);
mark(left(goal),11,ink);
text(285,493,'Start at P5',ink,21,700);
text(260,132,'P7',ink,21,700,'end');
text(21,475,'19 jumps',teal,21,700);
key(28,130,slate,60);

// Draw every internal edge of the 36-point goal component and every exit.
const trapped=traps.AB,exits=[];
assert.equal(trapped.length,36);
for(const [i,p] of trapped.entries()) {
  for(const q of trapped.slice(0,i))if(close(p,q))path([right(p),right(q)],'#92a8ad',2.4);
  for(const q of [strip.A,strip.B])if(close(p,q))exits.push([p,q]);
}
assert.equal(exits.length,3);
for(const [p,q] of exits)path([right(p),right(q)],rust,4.4,'6 5');
for(const p of trapped)mark(right(p),6.8,ink,paper,1.35);
mark(right(goal),11,ink);
text(700,208,'P7',ink,21,700,'end');
for(const k of ['A','B']){
  const [x,y]=right(letters[k]);
  mark([x,y],13,rust,paper,1.7);cross(x,y);
  text(x-22,y+7,k,rust,22,700,'end');
}
text(555,121,'36 primes',ink,22,700);
text(555,149,'3 jumps out',rust,20,600);
key(900,478,slate);
text(6,538,'The green walk uses I, A and D.',teal,20,600);
text(536,538,'Every exit lands on A or B.',rust,20,600);
line(5,564,1019,564,'#b2c4c8',1.5);
text(8,604,'The six jumps between X and Y',ink,27,700);
text(1016,604,'Read from left to right.',slate,20,500,'end');
const placement=[
  [[X,776]],
  [[[-10,67],666],[[-13,64],776],[[-8,61],886]],
  [[letters.I,666],[[-7,64],776],[letters.B,886]],
  [[letters.A,718],[letters.C,854]],
  [[letters.D,650],[letters.E,714],[letters.F,778],[letters.G,842],[letters.H,906]],
  [[[7,64],733],[[9,64],869]],
  [[Y,776]]
];
const positions=new Map();
for(const [i,group] of placement.entries()) {
  const x=56+i*152;
  assert.deepEqual(group.map(([p])=>tag(p)).sort(),layers[i+9].map(tag).sort());
  for(const [p,y] of group)positions.set(tag(p),[x,y]);
  text(x,960,i===0?'Jump 9':String(i+9),slate,20,600,'middle');
}
const trip=new Set(trail.flatMap((p,i)=>i?[tag(trail[i-1])+';'+tag(p)]:[]));
for(const highlighted of [false,true]){
  for(const [p,q] of edges) {
    const a=positions.get(tag(p)),b=positions.get(tag(q));
    if(!a||!b||trip.has(tag(p)+';'+tag(q))!==highlighted)continue;
    assert.equal(b[0]-a[0],152);
    path([a,b],highlighted?teal:'#79959b',highlighted?5.8:3);
  }
}
for(const [z,pos] of positions) {
  const k=names.get(z);
  if(k)label(pos,k,col(k),20);
  else if(z===tag(X)||z===tag(Y))label(pos,z===tag(X)?'X':'Y',ink,21);
  else mark(pos,9,ink,paper,2);
}
const svg='<svg xmlns="http://www.w3.org/2000/svg" width="'+W+'" height="'+H+
  '" viewBox="0 0 '+W+' '+H+'" role="img"><title>Thirty primes on a fence</title>'+
  '<desc>One shortest walk through port 6, the closed component after erasing A and B, and every choice from jump 9 through jump 15.</desc>'+
  '<g font-family="Arial, Helvetica, sans-serif" stroke-linecap="round" stroke-linejoin="round">\n'+out.join('\n')+
  '\n</g></svg>\n';
writeFileSync(new URL('thirty.svg',import.meta.url),svg);
