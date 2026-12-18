// Two vertical cuts for the same K40 ring.
import assert from 'node:assert/strict';
import {ink,blue,red,gray,green,text,mid,line,path,dot,box,write} from './build.mjs';
import {P,Z,Q,U,V,one,two,layers,arcs,real} from '../evidence/columns/lines.mjs';
import {screenOfWalks} from '../evidence/columns/screen.mjs';

const sea='#CAEAE2', amber='#F3C27F', pale='#F6FAFB';
const hair='#CAD5DC', dark='#88422B';
const grid=(x,y,scale)=>(a,b)=>[x+a*scale,y-b*scale];
const thick=(v,c)=>path('M'+v.join(' L'),c,3);
function strip(x0,x1,low,high,xy,data,scale){
  const [left,top]=xy(x0-.5,high+.5),[right,bottom]=xy(x1+.5,low-.5);
  assert.equal(right-left,(x1-x0+1)*scale);
  let s=box(left,top,right-left,bottom-top,pale);
  for(const [arr,color] of [[data.B,amber],[data.A,sea]]){
    let d='M '+[left,bottom];
    for(let x=x0;x<=x1;x++) {
      const y=xy(x,Math.max(low-.5,Math.min(high+.5,arr[x]+.5)))[1];
      d+=' V '+y+' H '+xy(x+.5,0)[0];
    }
    s+=path(d+' V '+bottom+' Z','none',0,'',color);
  }
  return s;
}

{
let s=mid(505,25,'Where can we leave the green?',26,ink,700);
const xy=grid(66,184+400*2,2);
s+=strip(0,450,400,472,xy,one,2);
for(const k of [410,440,470]){
  s+=text(49,xy(0,k)[1]+6,k,18,gray,'end');
  s+=line(xy(0,k),xy(450,k),'#809EA9',.85,'2 6');
}
s+=line(xy(262,400),xy(262,472),ink,1.6,'5 6');
for(const x of [0,100,200,262,350,450])s+=mid(xy(x,400)[0],210,x,19,x===262?ink:gray,x===262?700:400);
s+=dot(xy(...Z),6.5,red,'white',2);
s+=mid(984,xy(...Z)[1]+7,'Z',22,red,700);
s+=line([57,224],[978,224],hair,1.6);

const lens=grid(86-435*17,501+444*17,17);
s+=strip(435,450,444,458,lens,one,17);
const scope=[435,440,445,450];
let found=0,count=0;
for(let x=435;x<=450;x++)for(let y=444;y<=458;y++){
  const p=[x,y],near=(x-Z[0])**2+(y-Z[1])**2<=40,is=real(p);
  if(near)count++;
  if(is&&near)found++;
  s+=dot(lens(x,y),is?5.4:near?2.4:1.6,is?ink:near?gray:'#93AFB3');
}
assert.deepEqual([found,count],[3,71]);
for(const k of [444,448,452,456])s+=text(65,lens(0,k)[1]+6,k,18,gray,'end');
for(const x of scope)s+=mid(lens(x,0)[0],535,x,19,gray);
const [a,b]=lens(...Z), r=Math.sqrt(40)*17;
const upper=b-r;
s+=path('M '+[a,b+r]+' A '+r+' '+r+' 0 0 1 '+[a,upper],dark,2.2,'5 5');
s+=thick([P,Z,Q].map(p=>lens(...p)),ink);
for(const [p,k,fill] of [[P,'P',green],[Z,'Z',red],[Q,'Q',blue]]){
  const [x,y]=lens(...p);
  s+=dot([x,y],7.4,fill,'white',2);
  s+=line([x+10,y],[366,y],fill,1.8);
  s+=text(374,y+7,k,23,fill,'start',700);
}

s+=text(475,267,'4,112 sites in orange',27,ink,'start',700);
s+=text(475,300,'There is just one prime among them.',22);
for(const [p,k,color,y,note] of [
  [Q,'Q',blue,357,'above the orange'],
  [Z,'Z',red,410,'the only way out'],
  [P,'P',green,463,'still in the green']]){
  s+=dot([484,y-8],7,color);
  s+=text(507,y,k,24,color,'start',700);
  s+=text(551,y,'('+p.join(', ')+')',23);
  s+=text(723,y,note,22,ink);
}
s+=text(475,520,'The dotted arc is one jump from Z.',21,gray);
write('belt.svg',1010,545,'Where can we leave the green?',
'All 451 columns of the belt at the top. The first column of tiles takes us to x equals 262. The enlarged corner shows the only prime in the orange at x equals 450, height 60,010,451. The only other primes in reach in this strip are P and Q on opposite sides.',s);
}

{
const origin=[79-420*6.5,546+400*6.5];
const xy=grid(...origin,6.5);
let s=mid(340,26,'How far is it from P to Q?',26,ink,700);
s+=strip(420,497,400,478,xy,two,6.5);
for(const x of [426,450,475,497]){
  s+=mid(xy(x,0)[0],578,x,19,gray);
  s+=line(xy(x,400),xy(x,477),gray,1.6,x===497?'':'4 7');
}
for(const y of [405,428,451,478])s+=text(61,xy(0,y)[1]+6,y,18,gray,'end');

for(const [p,q] of arcs){
  const paid=p===layers[29][0]&&q===layers[30][0];
  s+=line(xy(...p),xy(...q),paid?red:ink,paid?5:2.3);
}
// A reader can enter and leave at the same side of a fork. Indicate the
// direction on unbranched edges, leaving the prime positions unobscured.
for(const k of [2,5,10,20,22,30,36,39,40]){
  const [p]=layers[k-1],[q]=layers[k];
  assert.equal(layers[k-1].length+layers[k].length,2);
  const [x,y]=xy(...p),[a,b]=xy(...q),len=Math.hypot(a-x,b-y);
  const atArrow=(i,j)=>[(x+a)/2+((a-x)*i-(b-y)*j)/len,(y+b)/2+((b-y)*i+(a-x)*j)/len];
  const colour=k===30?red:ink;
  s+=path('M '+atArrow(-4.5,-5)+' L '+atArrow(5.6,0)+' L '+atArrow(-4.5,5)+' Z',colour,1,'',colour);
}
for(const p of layers.flat())s+=dot(xy(...p),4.7,ink,'white',1);
s+=path('M '+[P,Z,Q].map(p=>xy(...p)).join(' L '),red,2,'3 5');
for(const [p,letter,color,dx,dy] of [[P,'P',green,-30,4],[Q,'Q',blue,-31,-2],[Z,'Z',red,21,2],
                                     [U,'U',red,15,9],[V,'V',red,15,-9]]){
  const [x,y]=xy(...p);
  s+=dot([x,y],7.3,color,'white',2);
  s+=text(x+dx,y+dy+6,letter,21,color,'start',700);
}
const [x,y]=xy(...Z);
s+=line([x-8,y+8],[x+8,y-8],red,3);
s+=line([628,25],[628,555],hair,1.5);
s+=mid(807,26,'One walk per pixel',26,ink,700);
s+=mid(807,76,'640 ways to get to U',23);
s+=mid(807,112,'480 ways to finish from V',23);
const {bands,color}=screenOfWalks(layers);
for(const [t,left,top,label] of [[28,652,158,'28'],[29,823,158,'29. All at U'],
                               [30,652,327,'30. All at V'],[31,823,327,'31']]){
  let u=0;
  for(const {index,length} of bands(t)){
    if(t<=29)s+=box(left+u/4.5,top,length/4.5,480/4.5,color(t,index));
    else s+=box(left,top+u/4.5,640/4.5,length/4.5,color(t,index));
    u+=length;
  }
  assert.equal(u,t<30?640:480);
  s+=mid(left+71,top+136,label,22,ink,650);
}
s+=mid(807,521,'Jump 30. Four units up.',24,red,700);
s+=mid(807,557,'Every time.',23);
write('forty-nine.svg',985,589,'How far is it from P to Q?',
'The 307,200 fastest walks after erasing Z use 73 sites. They go down to the left, then back up at the right edge. One column of pixels per approach, one row per finish. After 28 jumps two vertical bands, after 29 jumps everyone at U, after 30 jumps everyone at V, then three horizontal bands.',s);
}
