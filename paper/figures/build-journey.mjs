// All heights and the longest wait in these two plots come from the walk.
// Distances are compared before taking square roots.
import {readFileSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {ink,red,green,gray,text,mid,dot,path,line,box,write} from './build.mjs';

const root=new URL('../../verification/origin-walk/',import.meta.url);
const data=gunzipSync(readFileSync(new URL('k34.steps.gz',root)),{maxOutputLength:50000000});
const meta=JSON.parse(readFileSync(new URL('k34.json',root)));
assert.equal(createHash('sha256').update(data).digest('hex'),meta.sha256);
assert.equal(data.length,meta.facts.jumps);
const n=data.length;
let x=1,y=1,record=2,last=0,lo=2,at=0,best={wait:0},records=0;
let all='M',part='M',loss=0;
const X=i=>66+i*398/n, Y=d=>342-d*278/25000000;
const coord=(x,y)=>x.toFixed(2)+' '+y.toFixed(2)+' ';
const marks=[];
for(let i=0;i<=n;i++){
  if(i){
    const code=data[i-1],u=Math.floor(code/11)-5,v=code%11-5;
    assert(u*u+v*v>0&&u*u+v*v<=34);
    x+=u;y+=v;
  }
  const r=x*x+y*y;
  assert(x>=0&&y>=x&&Number.isSafeInteger(r)&&r<=589977476476321);
  if(r>record){
    records++;
    if(i-last>best.wait){
      best={wait:i-last,left:last,low:at,right:i,lo,record,high:r,x,y};
    }
    record=lo=r;at=last=i;
  }else if(r<lo){lo=r;at=i;}
  if(i%10000===0||i===n)all+=coord(X(i),Y(Math.sqrt(r)));
  if(i%1000000===0||i===n)marks.push([i,Math.sqrt(r)]);
}
assert.deepEqual([x,y],[3587889,24023000]);
assert.equal(last,n);
const {left,right,low,lo:bottom,record:high,wait}=best;
loss=Math.sqrt(high)-Math.sqrt(bottom);
assert(low>left&&low<right);
const lab=v=>String(v).replace(/\B(?=(\d{3})+(?!\d))/g,',');
const X2=i=>585+381*(i-left)/wait;
const Y2=r=>68+(Math.sqrt(high)-Math.sqrt(r))*263/loss;
x=best.x;y=best.y;
const sample=[];
for(let j=right;j>=left;j--){
  const r=x*x+y*y;
  if(j===right)assert.equal(r,best.high);
  else assert(r<=high);
  if(j===left)assert.equal(r,high);
  if(j===low)assert.equal(r,bottom);
  sample.push([X2(j),Y2(r)]);
  const code=data[j-1];
  x-=Math.floor(code/11)-5;
  y-=code%11-5;
}
// Plot the full vertical range within each column, including single steps.
const cols=[];
for(const [u,v] of sample.reverse()){
  const col=Math.floor(u*4);
  if(!cols.length||cols.at(-1).col!==col)cols.push({col,u,first:v,min:v,max:v,last:v});
  const c=cols.at(-1);
  c.min=Math.min(c.min,v);c.max=Math.max(c.max,v);c.last=v;
}
for(const c of cols){
  part+=coord(c.u,c.first);
  if(c.min!==c.max)part+=coord(c.u,c.min)+coord(c.u,c.max)+coord(c.u,c.last);
}
const pale='#d4dfe4';
let s=mid(246,29,'Distance from zero',24,ink,700)+mid(755,29,'When do I set another record?',24,ink,700);
s+=line([502,8],[502,443],pale);
for(const r of [0,5,10,15,20,25]){
  const h=Y(r*1e6);
  s+=line([66,h],[464,h],pale,1.5)+text(55,h+6,r?r+'M':'0',18,gray,'end');
}
for(let i=0;i<=n;i+=2000000){
  s+=line([X(i),342],[X(i),349],gray,1.6)+mid(X(i),371,i?i/1e6+'M':'0',18,gray);
}
s+=path(all,green,4);
for(const [i,r] of marks)s+=dot([X(i),Y(r)],4.5,green,'white',1.1);
const u=X(left),v=Y(Math.sqrt(high));
s+=line([u,v+12],[u,v+48],red,1.8);
s+=path('M '+(u-6)+' '+(v+22)+' L '+u+' '+(v+10)+' L '+(u+6)+' '+(v+22),'none',0,'',red);
s+=text(u-28,v+71,'See detail at right',18,red,'middle',600);
s+=mid(258,408,lab(n)+' jumps',22,ink,650);
s+=mid(258,437,'One dot every million jumps',18,gray);
s+=line([585,68],[966,68],green,2,'7 5');
s+=text(576,75,'0',18,ink,'end');
const step=loss>10000?5000:loss>4000?2000:1000;
for(let i=step;i<loss;i+=step){
  const y=68+263*i/loss;
  s+=line([585,y],[966,y],pale,1.5);
  s+=text(576,y+6,'−'+i/1000+'k',18,gray,'end');
}
s+=path(part,red,2.1);
for(const [i,r] of [[left,high],[right,best.high],[low,bottom]])s+=dot([X2(i),Y2(r)],5.7,i===low?red:green,'white',1.5);
s+=mid(776,376,lab(wait)+' jumps to get ahead again',21,ink,650);
s+=mid(776,412,'At the lowest point we are '+lab(Math.round(loss)),19,red,600);
s+=mid(776,438,'units nearer to zero.',19,red,600);
write('journey.svg',1000,456,'From one and one to E',
  'The route at left slows down as it gets farther out. At right we enlarge the longest interval between two successive records in distance from zero.',s);
console.log({records,...best,loss,marks});
