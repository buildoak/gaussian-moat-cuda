// All 203 sites. The scale changes between the two views.
import {ink,green,red,blue,gray,mid,dot,line,path,box,write} from './build.mjs';
import {board,lens,U,V,M,gap,group} from '../evidence/split/data.mjs';

const at=([x,y])=>[249+22*(x-1471),232-22*(y-66900091)];
const zoom=([x,y])=>[744+41*(x-1476),232-41*(y-66900093)];
const cross=([x,y],r,c,w)=>path('M'+(x-r)+' '+(y-r)+'l'+2*r+' '+2*r+
  'M'+(x+r)+' '+(y-r)+'l'+(-2*r)+' '+2*r,c,w);
const square=([x,y],r,col)=>box(x-r,y-r,2*r,2*r,col);
let s=mid(248,28,'One way in',27,ink,700)+mid(743,28,'Can we split the jump?',27,ink,700);
s+=path('M496 10V463','#d9e2e5',1.7);
for(const {p,at:d} of board){
  s+=square(at(p),11.1,d<=39?'#eaf1f4':'#fae4d7');
}
for(const {p,d,at:k} of board)if(d>1){
  s+=k===40 ? cross(at(p),5,red,2.4) : dot(at(p),2.5,'#829aa6');
}
for(let i=0;i<group.length;i++)for(const p of group.slice(i+1)){
  s+=line(at(group[i]),at(p),green,2.8);
}
s+=line(at(U),at(V),'white',7)+line(at(U),at(V),red,3.6);
for(const p of group)s+=dot(at(p),8,green,'white',1.8);
s+=dot(at(U),8.5,blue,'white',1.8);
s+=mid(425,155,'U',23,blue,700);
s+=line([303,220],[330,247],ink,1.3)+mid(341,266,'V',22,green,700);
s+=mid(249,453,'Four primes. Six jumps between them.',22,green,600);

for(const {p} of lens)s+=square(zoom(p),20.1,'#edf3f5');
for(const {p} of lens)s+=dot(zoom(p),3,'#8aa0a9');
s+=line(zoom(U),zoom(V),'white',7.4)+line(zoom(U),zoom(V),red,3.8);
s+=line(zoom(U),zoom(M),ink,2.8,'8 7')+line(zoom(M),zoom(V),ink,2.8,'8 7');
s+=dot(zoom(U),10,blue,'white',2)+dot(zoom(V),10,green,'white',2);
s+=dot(zoom(M),12,'white')+cross(zoom(M),7,red,3.5);
s+=mid(900,198,'U',24,blue,700)+mid(589,282,'V',24,green,700);
s+=mid(682,177,'M',23,red,700)+mid(807,177,'4',22,ink,700);
s+=mid(627,222,'√8',22,ink,700)+mid(764,260,'√40',22,red,700);
s+=mid(744,453,'41 possible middle squares. No prime.',22,ink,600);
write('split.svg',990,470,'Can we split the jump?',
  'Left, all 203 lattice sites within reach of the four green primes at squared limit 40. Only the blue prime U can enter, by jumping to V. Right, at larger scale, all 41 possible middle squares if we replace that jump by two of length at most six. The norm at M has a divisor of 66,288,109.',s);
