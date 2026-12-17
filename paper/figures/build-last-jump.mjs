import fs from 'node:fs';
import {sites,P,T,C,norm,dist,sub} from './last-jump-points.mjs';
const ink='#172F40',green='#08776B',gray='#526C79',blue='#285C9D',red='#BC5029',pale='#D9E2E5';
const rnd=x=>+x.toFixed(3),esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;');
const text=(x,y,s,c=ink,z=19,bold=400,anchor='start')=>`<text x="${rnd(x)}" y="${rnd(y)}" font-size="${z}" font-weight="${bold}" fill="${c}" text-anchor="${anchor}">${esc(s)}</text>`;
const path=(d,c,w=1.5,f='none',dash='')=>`<path d="${d}" fill="${f}" stroke="${c}" stroke-width="${w}" ${dash?'stroke-dasharray="'+dash+'"':''}/>`;
const line=(p,q,c,w=1.5,dash='')=>path('M'+p+'L'+q,c,w,'none',dash);
const circle=([x,y],r,f='none',c='none',w=1.5,dash='')=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" stroke="${c}" stroke-width="${w}" ${dash?'stroke-dasharray="'+dash+'"':''}/>`;
const cross=([x,y],r,c,w)=>path(`M${x-r} ${y-r}l${2*r} ${2*r}m0 ${-2*r}l${-2*r} ${2*r}`,c,w);
const group=(x,y,s)=>`<g transform="translate(${x} ${y})">${s}</g>`;
const svg=(w,h,title,s,desc='')=>`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${esc(title)}">
<title>${esc(title)}</title><desc>${esc(desc)}</desc>
<rect width="100%" height="100%" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round" stroke-linecap="round">
${s.replaceAll('><','>\n<')}
</g></svg>\n`;
const local=(cx,cy,unit)=>(x,y)=>[rnd(cx+x*unit),rnd(cy-y*unit)];
// P is our local origin. The actual radial edges are circular. Their sagitta
// over this window is < 0.000001 unit. Sample actual heights at half steps.
function height(x,w){ const r=80000000+w-6,a=P[0]+x;return Math.sqrt((r-a)*(r+a))-P[1]; }
function boundary(xy,w,left,right,color,weight,dash=''){
  const points=Array.from({length:33},(_,i)=>{const x=left+(right-left)*i/32;return xy(x,height(x,w))});
  return path('M'+points.join('L'),color,weight,'none',dash);
}
function field(mode='paper'){
 const xy=local(202,279,22), a=xy(0,0),b=xy(-1,5),c=xy(0,6);
 const fromTip=mode==='tip',paper=mode==='paper';
 let s='';
 if(mode!=='wide'&&!fromTip)s+=boundary(xy,15787,-7.42,6.42,blue,1.35,'5 4');
 if(mode!=='narrow'&&!fromTip)s+=boundary(xy,15788,-7.42,6.42,blue,1.7);
 if(!fromTip)s+=circle(a,132,'none',ink,2);
 if(paper||fromTip)s+=circle(b,132,'none',green,2.1,'8 5');
 for(const r of sites){
   if(r.x< -7||r.x>6||r.y< -6||r.y>11)continue;
   const p=xy(r.x,r.y),inside=(fromTip?r.b:r.a)<=36;
   if(r.prime) s+=circle(p,5.2,'white',ink,2.2);
   else s+=circle(p,inside?2.1:1.7,inside?'#8A9CA7':'#B9C8D0');
 }
 for(const k of [-6,-3,0,3,6])s+=text(xy(k,0)[0],438,String(k).replace('-','−'),gray,18,400,'middle');
 for(const k of [-6,0,5,6,11])s+=text(24,xy(0,k)[1]+6,String(k).replace('-','−'),gray,18,400,'end');
 s+=text(368,438,'Δa',ink,18,700)+text(5,18,'Δb',ink,18,700);
 s+=path('M'+xy(-7,-5)+'L'+xy(-3,-3)+'L'+a,green,3.3);
 if(!fromTip)s+=line(a,xy(3,-1),ink,1.8);
 s+=line(a,b,green,4.2);
 for(const p of [xy(-7,-5),xy(-3,-3),a,b])s+=circle(p,p===a||p===b?7.4:5.5,green,'white',1.2);
 if(!fromTip)s+=circle(c,7,'white')+cross(c,5.5,red,3.1);
 const tag=(x,y,t,color)=>text(x,y,t,color,20,700).replace('<text ','<text paint-order="stroke" stroke="white" stroke-width="4" ');
 s+=line([132,127],[172,163],green,1.5)+tag(208,272,'P',ink)+tag(118,127,'T',green);
 if(!fromTip)s+=line([232,118],[209,140],red,1.5)+tag(232,117,'C',red);
 return s;
}
function magnify(mode='paper'){
 const xy=local(193,354,51);
 let s='';
 for(let x=-3;x<=3;x++)s+=line(xy(x,4.18),xy(x,6.43),pale,1.1);
 for(let y=5;y<=6;y++)s+=line(xy(-3.62,y),xy(3.62,y),pale,1.1);
 const x=3.62,y=Math.sqrt(36-x*x);
 s+=path('M'+xy(-x,y)+'A306 306 0 0 1 '+xy(x,y),ink,2);
 for(const w of [15787,15788]){
   const lower=w===15787;
   if((lower&&mode==='wide')||(!lower&&mode==='narrow'))continue;
   s+=boundary(xy,w,-3.62,3.62,blue,2.1,lower?'7 5':'');
   const end=xy(3.62,height(3.62,w));
   s+=line(end,[393,end[1]],blue,2,lower?'7 5':'');
   s+=text(400,end[1]+6,lower?'80 015 781':'80 015 782',blue,19,700);
 }
 for(let y=5;y<=6;y++)for(let x=-3;x<=3;x++){
   const p=xy(x,y);
   if(x===-1&&y===5)s+=circle(p,8,green,'white',1.6);
   else if(x*x+y*y>36)s+=circle(p,2.35,'#A8BAC4');
   else s+=circle(p,8,'white')+cross(p,5.7,x===0&&y===6?red:gray,3);
 }
 s+=text(205,37,'C',red,20,700)+text(126,83,'T',green,20,700,'end');
 for(let x=-3;x<=3;x++)s+=text(xy(x,0)[0],158,String(x).replace('-','−'),gray,18,400,'middle');
 s+=text(372,158,'Δa',ink,18,700);
 return s;
}
const key=line([44,469],[81,469],ink,2)+text(91,475,'From P',ink,19,700)+line([206,469],[251,469],green,2.2,'8 5')+text(261,475,'From T',green,19,700);
const labels=(
 text(12,203,'Width',gray,18,700)+text(146,203,'Collar sites within 6 of P',gray,18,700)+text(392,203,'Primes',gray,18,700)+
 line([12,214],[495,214],pale)+
 line([12,236],[42,236],blue,2,'7 5')+text(54,243,'15 787',ink,21,700)+text(146,243,'8',ink,21)+text(392,243,'1',green,21,700)+
 line([12,271],[42,271],blue,2)+text(54,278,'15 788',ink,21,700)+text(146,278,'1',ink,21)+text(392,278,'0',red,21,700)+line([12,293],[495,293],pale)+
 circle([20,324],7,green)+text(41,331,'T = P + (−1, 5)',green,20,700)+text(276,331,'1² + 5² = 26 ≤ 36',ink,19)+
 text(41,359,'80 015 781 < |T| < 80 015 782',ink,20)+
 cross([20,396],6,red,3.2)+text(41,403,'C = P + (0, 6)',red,20,700)+text(276,403,'0² + 6² = 36',ink,19)+
 text(41,431,'|C|² = 5 × 1 280 505 083 114 777',ink,20)+
 text(12,475,'The only jump from T leads back to P.',ink,19)
);
const title='Two outer collars and the final six-unit jump test';
const desc='Offsets from P = (6707371, 79734156). Solid and dashed circles have radius six and centres P and T. The magnified cap shows all eight lattice sites in reach from P at width 15787. Only T is prime. At width 15788 only C remains geometrically possible, but its squared radius is a multiple of five. Other routes are outside this local test.';
const save=(file,s)=>fs.writeFileSync(new URL(file,import.meta.url),s);
save('last-jump.svg',svg(940,493,title,field()+key+group(420,0,magnify()+labels),desc));
const candidates=sites.filter(r=>r.a<=36&&r.n>=80015781**2).map(r=>{
 let divisor=null;
 if(!r.prime)for(let d=2;d*d<=r.n;d++)if(r.n%d===0){divisor=d;break;}
 if(!r.prime&&!divisor) throw Error('Composite site lacks a divisor');
 return {...r,divisor};
});
