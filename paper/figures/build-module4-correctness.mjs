// Section 4 proof diagrams. All geometric fixtures checked below; no prime claim.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const dir=path.dirname(fileURLToPath(import.meta.url));
const ink='#172F40', green='#08776B', blue='#285C9D', red='#BC5029', grey='#627684';
const paleGreen='#D9F0EA', paleBlue='#E1ECFB', paleGrey='#EDF2F5', rule='#CAD6DD';
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const text=(x,y,s,size=20,color=ink,anchor='start',weight=400)=>
  `<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${color}" text-anchor="${anchor}">${esc(s)}</text>\n`;
const mid=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const title=(x,y,s,color=ink)=>text(x,y,s,23,color,'start',700);
const line=(x,y,u,v,color=ink,w=2,dash='')=>
  `<path d="M${x} ${y} L${u} ${v}" stroke="${color}" stroke-width="${w}" stroke-dasharray="${dash||'none'}" fill="none"/>\n`;
const rect=(x,y,w,h,fill,stroke='none',sw=2,dash='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" stroke-dasharray="${dash||'none'}"/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=2.5)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
const arrow=(x,y,u)=>line(x,y,u,y)+line(u-9,y-6,u,y)+line(u-9,y+6,u,y);
function write(name,h,label,desc,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${h}" viewBox="0 0 940 ${h}" role="img" aria-labelledby="title desc">
<title id="title">${esc(label)}</title><desc id="desc">${esc(desc)}</desc>
<rect width="940" height="${h}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round" stroke-linecap="round">
${body}</g></svg>\n`;
  fs.writeFileSync(path.join(dir,name+'.svg'),svg);
}
// Exact lattice sections of one closed tile column, S=4, radii 5 and16.
const S=4,rin=5,rout=16, col=1, sections=[];
for(let a=col*S;a<=(col+1)*S;a++){
  const rows=[];for(let b=0;b<=rout;b++)if(b>=a&&a*a+b*b>=rin*rin&&a*a+b*b<=rout*rout)rows.push(b);
  assert(rows.length); sections.push({a,rows});
}
const vals=[...new Set(sections.flatMap(s=>s.rows))].sort((a,b)=>a-b);
assert.equal(vals.length,vals.at(-1)-vals[0]+1);
assert.deepEqual(sections.map(s=>[s.a,s.rows[0],s.rows.at(-1)]),[[4,4,15],[5,5,15],[6,6,14],[7,7,14],[8,8,13]]);
const occupied=Array.from({length:5},(_,j)=>j).filter(j=>vals.some(b=>b>=j*S&&b<=(j+1)*S));
assert.deepEqual(occupied,[0,1,2,3]);
const px=a=>82+22*(a-4),py=b=>416-22*b;
let b=title(12,28,'One column of closed squares')+title(474,28,'One neighbour carries the corner');
b+=line(451,10,451,473,rule,1.5);
for(const j of occupied){
  b+=rect(px(4),py(4*j+4),88,88,j%2?paleGrey:'white');
  b+=mid(217,py(4*j+2)+6,'j = '+j,18,ink);
}
for(const v of [0,4,8,12,16]){
  b+=line(60,py(v),185,py(v),grey,1.5,'5 4')+text(51,py(v)+6,v,18,ink,'end');
}
b+=text(12,70,'b',21);
for(const a of [4,8])b+=line(px(a),py(0),px(a),py(16),grey,1.5);
for(const sec of sections){
  const x=px(sec.a);
  b+=line(x,py(sec.rows[0]),x,py(sec.rows.at(-1)),green,3);
  for(const v of sec.rows)b+=dot(x,py(v),4.6,ink);
  b+=mid(x,442,sec.a,18);
}
b+=text(192,442,'a',21)+text(268,98,'S = 4',21)+text(268,131,'Radii 5 and 16',20);
b+=text(268,189,'Every height',20)+text(268,215,'from 4 to 15',20)+text(268,241,'occurs.',20);
b+=dot(px(4),py(4),10,'none',red,2.5)+line(94,py(4),256,py(4),red,1.7);
b+=text(268,334,'Only (4, 4)',20,red,'start',700)+text(268,360,'reaches the',20)+text(268,386,'bottom tile.',20);
b+=text(12,473,'Dots show admissible lattice points.',19);
// Schematic face strips of U, with the common overlap at the corner.
const x0=700,y0=235,cell=152,c=20;
for(let x=-c;x<=c;x++)for(let y=-c;y<=c;y++){
  assert(x>=-cell-c&&x<=c&&y>=-c&&y<=cell+c);
  assert(Math.abs(x)<=c&&Math.abs(y)<=c);
}
b+=rect(x0-cell,y0,cell,cell,paleGrey,grey)+rect(x0,y0-cell,cell,cell,paleGrey,grey);
b+=rect(x0,y0,cell,cell,'white',grey,1.5,'6 6');
b+=rect(x0-cell-c,y0-c,cell+2*c,2*c,paleGreen)+rect(x0-c,y0-cell-c,2*c,cell+2*c,paleGreen);
b+=rect(x0-cell,y0-cell,cell,cell,'none',green,2.5);
b+=rect(x0-cell-c,y0-cell-c,cell+2*c,cell+2*c,'none',green,2,'7 6');
b+=rect(x0-c,y0-c,2*c,2*c,paleBlue,blue);
for(const [x,y,name,color] of [[620,151,'U',green],[620,313,'T',ink],[785,151,'T′',ink]]){
  b+=mid(x,y,name,24,color,700)+mid(x,y+26,'active',19,color);
}
b+=mid(776,303,'Other',19)+mid(776,328,'candidate',19);
b+=dot(x0+8,y0-9,5,ink)+text(727,220,'w',21,ink,'start',700);
b+=line(486,421,532,421,green,2,'7 6')+text(547,428,'Halo of U',19);
b+=rect(680,411,20,20,paleBlue,blue)+text(714,428,'Shared overlap',19);
b+=text(486,473,'Both strips of U contain w.',19);
write('module4-grid-corner',485,'Integer occupancy and corner transfer',
 'For 4 ≤ a ≤ 8, integer heights 4 through 15 occur. The point (4, 4) alone activates the lowest square. In the separate schematic the diagonal overlap lies in the two relevant strips of U.',b);

// A neutral prefix class is the only link between the two new groups.
const edges=[[0,1],[0,2]],marks=[0,1,2];
assert.equal(edges.reduce((m,e)=>m|marks[e[0]]|marks[e[1]],0),3);
b=title(12,28,'Processed prefix')+title(372,28,'Next column')+arrow(600,21,676)+title(709,28,'After the joins');
b+=line(341,48,341,247,rule)+line(649,48,649,247,rule);
b+='<path d="M285 88 H133 C42 88 42 200 133 200 H285" fill="none" stroke="'+ink+'" stroke-width="4"/>';
b+=mid(183,138,'One class',21,ink,700)+mid(183,166,'(0, 0)',21);
for(const [y,mark,color,fill] of [[88,'I',green,paleGreen],[200,'O',blue,paleBlue]]){
  b+=line(285,y,414,y,grey,2.5,'7 6')+rect(272,y-13,26,26,'white',ink);
  b+=dot(414,y,23,fill,color)+mid(414,y+8,mark,23,color,700)+text(459,y+7,mark==='I'?'(1, 0)':'(0, 1)',21);
}
b+=dot(792,144,47,paleGreen,green,3)+mid(792,151,'(1, 1)',22,green,700);
b+=mid(180,273,'Two connected contacts',20)+mid(485,273,'Two separate groups',20)+mid(792,273,'One crossing',20,green,700);
write('module4-neutral-frontier',287,'An unmarked class can complete a crossing',
 'Two contacts of a retained unmarked class attach separately to inner- and outer-marked groups. The union carries both bits.',b);

// Only radial index sequence is depicted; not a Euclidean/prime path.
const K=16,R_inner=9,R_outer=29,sqrtK=Math.sqrt(K),B=R_outer-sqrtK;
const radii=[0,3,6,10,12,9,7,10,14,12,16,20,23,26,28];
for(let k=1;k<radii.length;k++)assert(Math.abs(radii[k]-radii[k-1])<=sqrtK);
const t=radii.findIndex(r=>r>=B);let s=-1;for(let k=0;k<t;k++)if(radii[k]<R_inner)s=k;
assert(s>=0&&s+1<t);assert(radii[s+1]>=R_inner&&radii[s+1]<R_inner+sqrtK);assert(radii[t]<R_outer);
assert(radii.slice(s+1,t+1).every(r=>r>=R_inner&&r<=R_outer));
assert.deepEqual([s,t],[6,13]);
const x=k=>183+k*50,y=r=>375-r*10;
b=title(12,27,'Radius')+text(925,27,'Schematic route with √K = 4',20,ink,'end');
for(const [low,high,fill,color,label] of [[R_inner,R_inner+sqrtK,paleGreen,green,'I'],[B,R_outer,paleBlue,blue,'O']]){
  b+=rect(165,y(high),742,y(low)-y(high),fill);
  b+=mid(922,y((high+low)/2)+7,label,21,color,700);
}
for(const [r,label] of [[R_outer,'Outer'],[B,'Outer − √K'],[R_inner+sqrtK,'Inner + √K'],[R_inner,'Inner'],[0,'']]){
  b+=line(165,y(r),907,y(r),r===0?ink:grey,1.4,r===0?'':'5 5');
  b+=text(112,y(r)+6,label,19,ink,'end')+text(150,y(r)+6,r,19,ink,'end');
}
b+=line(165,58,165,375,ink,1.5);
for(let k=1;k<radii.length;k++){
  const selected=k>s+1&&k<=t;
  b+=line(x(k-1),y(radii[k-1]),x(k),y(radii[k]),selected?green:grey,selected?4.5:2.2,k>t?'5 5':'');
}
for(const [k,r] of radii.entries()){
  const color=k===s?red:k===t?blue:k>s&&k<t?green:grey;
  b+=dot(x(k),y(r),[s,s+1,t].includes(k)?8:5,color);
  if(k%2===0||[s+1,t].includes(k))b+=mid(x(k),401,k,18);
}
b+=text(465,334,'Last below',19,red,'end',700)+text(465,357,'s = 6',19,red,'end');
b+=text(560,315,'Enter I at s + 1',20,green,'start',700)+line(542,285,555,301,green);
b+=text(814,66,'First in O at t = 13',20,blue,'end',700)+line(821,71,832,103,blue);
b+=mid(538,435,'Route index',20);
write('module4-barrier',446,'Extracting a crossing from a route with inward steps',
 'The last point below 9 before the first arrival at or above 25 is index 6. Indices 7 through 13 remain in the annulus and connect the collars.',b);
console.log({sectionPoints:sections.reduce((n,s)=>n+s.rows.length,0),integerHeights:vals,occupied,cornerHalfWidth:c,s,t});
