// Full-plane neighbourhood of the last prime, displayed at true scale.
import {ink,green,red,gray,text,mid,path,dot,box,line,write} from './build.mjs';
import {verify,letters,four} from './last-four.mjs';

const {sites,links}=verify();
const w=1000,h=470,unit=20;
const xy=([x,y])=>[326+x*unit,151-y*unit];
const pos=c=>xy(letters[c]);
const mint='#E8F4F1',hair='#C5D3D9',light='#98B1BB',pale='#E3E8EB',slate='#425C6C';
const number=v=>String(v).replace('-','−');
let out='';
for(const c of four)out+=dot(pos(c),unit*Math.sqrt(40),mint);
for(const v of [-12,-8,-4,0,4]){
  const [x,y]=xy([v,v]);
  out+=line([x,17],[x,430],v===0?hair:pale,1.5);
  out+=line([48,y],[463,y],v===0?hair:pale,1.5);
  out+=mid(x,456,number(v),18,slate);
  out+=text(36,y+6,number(v),18,slate,'end');
}
for(const {x,y,name,min} of sites)if(!name && min<=40)out+=dot(xy([x,y]),2.6,light);
const names={A:ink,B:ink,C:ink,T:ink,P:green,Q:red};
for(const [edge,distance] of links){
  const [a,b]=edge;
  const color=distance===40?green:names[b];
  const weight=edge==='AP'?6:edge==='CQ'?4:3;
  if(edge==='CQ')out+=line(pos(a),pos(b),color,weight,'8 8');
  else out+=line(pos(a),pos(b),color,weight);
}
// Place each letter inside its own marker so no site or edge is lost.
for(const [c,color] of Object.entries(names)){
  const [x,y]=pos(c);
  out+=dot([x,y],15.7,color,'white',2.5)+mid(x,y+7,c,20,'white',700);
}

out+=line([488,18],[488,452],hair,1.5);
const pair=(x,y,txt,a=ink)=>text(x,y,txt,20,a,'start',700);
const rule=y=>line([514,y],[990,y],hair,1.4);
out+=text(515,37,'Four primes near the end of the walk',25,ink,'start',700);
out+=text(515,70,'Offsets from T = (599 595 644, 609 775 515)',21,slate);
out+=rule(90);
for(const [i,c] of ['P','A','B','C','T','Q'].entries()){
  const x=516+159*(i%3),y=126+39*Math.floor(i/3);
  const [a,b]=letters[c].map(number);
  out+=pair(x,y,c,names[c])+text(x+26,y,'('+a+', '+b+')',21,ink);
}
out+=rule(189);
out+=pair(516,221,'K = 36')+text(618,221,'No way in. A, B, C and T form',21);
out+=text(618,249,'a whole component.',21);
out+=line([517,278],[581,278],green,6);
out+=pair(516,311,'K = 40',green)+text(618,293,'A joins C. Only P gets us in.',21);
out+=text(618,321,'P to A takes 6² + 2² = 40.',21);
out+=line([517,349],[581,349],red,4,'8 8');
out+=pair(516,383,'K = 50',red)+text(618,365,'A second way in opens.',21);
out+=text(618,393,'Q to C takes 5² + 5² = 50.',21);
out+=rule(413);
out+=dot([524,442],3.2,light)+text(541,449,'269 other sites, all with composite norms.',20,slate);
write('last-four.svg',w,h,'Four primes and one way in',
  'The four dark primes are connected at K = 36. At 40 exactly one edge from outside reaches them, from P to A. A second entry, from Q to C, is drawn dashed. The shaded area is the union of the four closed disks of squared radius 40.',out);
