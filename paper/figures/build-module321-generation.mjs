// Checked mathematical illustration of §3.2.1, not a CUDA execution trace.
// node paper/figures/build-module321-generation.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';

const S=12,C=2,ta=52,tb=102,rin=116,rout=128,selectedA=51;
const amin=ta-C,amax=ta+S+C,bmin=tb-C,bmax=tb+S+C,N=S+2*C+1;
const divisors=[2,3,5];
const trialPrime=n=>{if(n<2)return false;for(let d=2;d*d<=n;d++)if(n%d===0)return false;return true;};
const maxNorm=amax*amax+bmax*bmax;
const composite=new Uint8Array(maxNorm+1);composite[0]=composite[1]=1;
for(let p=2;p*p<=maxNorm;p++)if(!composite[p])for(let n=p*p;n<=maxNorm;n+=p)composite[n]=1;
const inDomain=(a,b)=>0<=a&&a<=b&&rin*rin<=a*a+b*b&&a*a+b*b<=rout*rout;
const residueMarks=(a,b)=>[(a+b)%2===0,a%3===0&&b%3===0,[2*a%5,(5-2*a%5)%5].includes(b%5)];
const sites=[];
for(let b=bmin;b<=bmax;b++)for(let a=amin;a<=amax;a++){
  const norm=a*a+b*b,marks=residueMarks(a,b),excluded=marks.some(Boolean),inside=inDomain(a,b),prime=trialPrime(norm);
  assert.deepEqual(marks,divisors.map(p=>norm%p===0));
  assert.equal(prime,!composite[norm]);
  assert(norm>10000);assert(!prime||!excluded);
  sites.push({a,b,norm,marks,excluded,inside,prime,accepted:!excluded&&inside&&prime});
}
assert.equal(sites.length,N*N);assert.equal(N,17);assert.equal(256+2*6+1,269);assert.equal(Math.ceil(269/32),9);
const column=sites.filter(p=>p.a===selectedA),survivors=column.filter(p=>!p.excluded);
assert.deepEqual(survivors.map(p=>p.b),[100,104,106,110,116]);
assert.deepEqual(survivors.filter(p=>!p.inside).map(p=>p.b),[100,104]);
assert.deepEqual(survivors.filter(p=>p.inside&&!p.prime).map(p=>p.b),[106,110]);
assert.deepEqual(column.filter(p=>p.accepted).map(p=>p.b),[116]);
// Simulate the coordinate transposition, then check all bits independently.
const bitmap=Array.from({length:N},()=>0);
for(const p of sites)if(p.accepted)bitmap[p.b-bmin]|=1<<(p.a-amin);
for(const p of sites)assert.equal(Boolean(bitmap[p.b-bmin]&(1<<(p.a-amin))),p.inside&&!composite[p.norm]);
const counts={sites:sites.length,candidates:sites.filter(p=>!p.excluded).length,clippedCandidates:sites.filter(p=>!p.excluded&&!p.inside).length,compositeCandidates:sites.filter(p=>!p.excluded&&p.inside&&!p.prime).length,accepted:sites.filter(p=>p.accepted).length};
assert.equal(counts.candidates,counts.clippedCandidates+counts.compositeCandidates+counts.accepted);

// Shared visual conventions, with all coordinates in SVG units.
const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',gray='#627684',pale='#EAF0F3',rule='#C2D0D6';
let body='';
function text(x,y,value,size=20,fill=ink,anchor='start',weight=400){
  const safe=String(value).replaceAll('&','&amp;').replaceAll('<','&lt;');
  body+=`<text x="${x}" y="${y}" font-size="${size}" fill="${fill}" text-anchor="${anchor}" font-weight="${weight}">${safe}</text>\n`;
}
function title(x,y,value,anchor='middle'){text(x,y,value,22,ink,anchor,700);}
function rect(x,y,w,h,fill='none',stroke='none',sw=1,extra=''){
  body+=`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
function dot(x,y,r,fill,stroke='none',sw=1){
  body+=`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
}
function line(x,y,u,v,stroke=gray,sw=1.5,extra=''){
  body+=`<line x1="${x}" y1="${y}" x2="${u}" y2="${v}" stroke="${stroke}" stroke-width="${sw}" ${extra}/>\n`;
}
const dashed='stroke-dasharray="6 5"';
function save(file,height,name,description){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img">
<title>${name}</title><desc>${description}</desc>
<rect width="940" height="${height}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  fs.writeFileSync(new URL(file,import.meta.url),svg);
  body='';
}
assert.equal(counts.accepted,28);
const pitch=15,px=(a,x)=>x+(a-amin)*pitch,py=b=>350-(b-bmin)*pitch;
assert(px(amax,0)>px(amin,0));assert(py(bmax)<py(bmin));
for(const [x,name] of [[151,'1   Select a column'],[466,'2   Sieve and test'],[791,'3   Set prime bits']])title(x,26,name);
text(151,60,'17 × 17 halo sites',19,gray,'middle');
text(466,60,'Exclusion mask for a = 51',19,gray,'middle');
text(791,60,'28 Gaussian primes',19,gray,'middle');
const left=57,right=681;
function axes(x){
  for(const a of [50,58,66])text(px(a,x),383,a,18,gray,'middle');
  for(const b of [100,108,116])text(x-15,py(b)+6,b,18,gray,'end');
  text(x+120,409,'a',19,ink,'middle',700);
  text(x-32,187,'b',19,ink,'middle',700);
}
axes(left);axes(right);
for(const p of sites)if(!p.inside)rect(px(p.a,left)-7.5,py(p.b)-7.5,pitch,pitch,'#DCE6EB');
for(let a=amin;a<=amax;a++){
  const x=px(a,left);
  line(x,py(bmin),x,py(bmax),a===selectedA?'#FADACE':rule,a===selectedA?12:1);
}
rect(px(ta,left),py(tb+S),S*pitch,S*pitch,'none',ink,2.4);
rect(left,py(bmax),(N-1)*pitch,(N-1)*pitch,'none',gray,1.7,dashed);
for(const p of sites)dot(px(p.a,left),py(p.b),p.a===selectedA?3.6:2,p.a===selectedA?red:gray);
text(px(selectedA,left),91,'a = 51',18,red,'middle',700);
rect(21,434,18,18,'white',ink,2);text(48,450,'Tile proper',19);
rect(176,434,18,18,'white',gray,1.7,dashed);text(204,450,'Halo',19);
rect(21,469,18,18,'#DCE6EB');text(48,485,'Outside the annulus',19);
const bx=343,cols=[384,416,448],mask=496,result=568;
for(const [x,label] of [[bx,'b'],...cols.map((x,i)=>[x,divisors[i]]),[mask,'OR'],[result,'Test']]){
  text(x,95,label,18,ink,'middle',700);
}
for(const p of column){
  const y=112+(bmax-p.b)*22;
  text(bx,y+6,p.b,18,ink,'middle');
  p.marks.forEach((mark,i)=>{
    rect(cols[i]-15,y-10,30,20,mark?'#F7DAD0':'#F2F5F7');
    text(cols[i],y+6,Number(mark),18,mark?red:gray,'middle',mark?700:400);
  });
  rect(mask-17,y-10,34,20,p.excluded?gray:'#D4E6FA');
  text(mask,y+6,Number(p.excluded),18,p.excluded?'white':blue,'middle',700);
  if(!p.excluded){
    const label=!p.inside?'Outside':p.prime?'Prime':'Composite';
    text(result,y+6,label,18,p.accepted?blue:ink,'middle',p.accepted?700:400);
  }
}
text(465,501,'1 excludes a site. Test each 0.',19,ink,'middle');
for(const p of sites){
  const x=px(p.a,right),y=py(p.b);
  rect(x-6.8,y-6.8,13.6,13.6,p.accepted?blue:pale);
  if(p.accepted&&p.a===selectedA)rect(x-9,y-9,18,18,'none',red,2.5);
}
rect(661,434,18,18,blue);text(688,450,'1 = prime',19);
rect(801,434,18,18,pale);text(828,450,'0 = other',19);
rect(661,469,18,18,'white',red,2.5);text(688,485,'Accepted site (51, 116)',19);
line(15,518,925,518,rule);
text(470,549,'S = 12    ·    C = 2    ·    116 ≤ |a + bi| ≤ 128    ·    Sieve divisors 2, 3 and 5',19,gray,'middle');
save('module321-generation.svg',561,'Generating the Gaussian primes in one tile','A checked halo of 289 sites is sieved in columns. For a = 51 the reduced sieve leaves five candidates. Two are outside the annulus, two have composite norms and one sets a bit in the final bitmap.');
const report={scope:'checked illustration, reduced sieve; not CUDA execution or certification',fixture:{S,C,ta,tb,rin,rout,amin,amax,bmin,bmax,selectedA},counts,selectedSurvivors:survivors,bitmapRowsIncreasingB:bitmap,checks:['289 residue masks versus norm divisibility','289 primality values: trial division versus Eratosthenes','289 final bits: row=b-bmin and column=a-amin','all prime norms exceed 10000; none removed by reduced sieve','selected column: 5 survivors = 2 clipped + 2 composites + 1 prime','geometric and bitmap coordinates: a rightward, b upward','production extent 269 and nine 32-bit words']};
console.log(JSON.stringify(report,null,2));
