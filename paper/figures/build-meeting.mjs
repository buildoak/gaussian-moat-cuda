// Figure 50. The representative of port 6, and two ways of wasting two jumps.
import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
const base=new URL('../evidence/release/thirty/dots.json',import.meta.url);
const {letters:{C,H},meeting:{r:R,j:J,trips,reduced,neighbours},walks,p6}=
  JSON.parse(readFileSync(base,'utf8'));
assert.deepEqual(p6[0],R);
assert.deepEqual(neighbours,[C,J]);
const d=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
assert.deepEqual([d(R,C),d(R,J),d(J,C),d(J,H),d(C,H),d(R,H)],[36,10,34,20,26,50]);
const same=(p,q)=>d(p,q)===0;
const cycle=trips.filter(w=>same(w[14],C)).length;
const through=trips.length-cycle;
assert.deepEqual([cycle,through],[40,16]);
for(const [i,w] of trips.entries()) {
  assert.deepEqual(w.slice(12,15),[C,R,same(w[14],C)?C:J]);
  if(!same(w[14],C))assert.deepEqual(w[15],H);
  assert.deepEqual([...w.slice(0,13),...w.slice(15)],walks[reduced[i]]);
}

const ink='#163441',slate='#425c66',sea='#006857',gold='#915500',rust='#ad371d',
  light='#c8d8d9',white='#fff',line='#b9cdce',ground='#f1f6f6';
const body=[];
const add=s=>body.push(s);
const label=(x,y,t,sz=21,c=ink,w=600,a='middle')=>
  add('<text x="'+x+'" y="'+y+'" font-size="'+sz+'" fill="'+c+'" font-weight="'+w+
      '" text-anchor="'+a+'">'+t+'</text>');
const segment=([a,b],[x,y],c=ink,w=3,dash='')=>
  add('<line x1="'+a+'" y1="'+b+'" x2="'+x+'" y2="'+y+'" stroke="'+c+'" stroke-width="'+w+'"'+
      (dash?' stroke-dasharray="'+dash+'"':'')+' />');
const circle=([x,y],r,c,edge='none',w=2)=>
  add('<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" stroke="'+edge+'" stroke-width="'+w+'"/>');
function point([x,y],t,c=ink){
  circle([x,y],17,c,white,2.4);
  label(x,y+7,t,21,white,700);
}
function arrow([x,y],[a,b],c=rust,bias=0){
  const n=Math.hypot(a-x,b-y), u=(a-x)/n,v=(b-y)/n;
  const loc=(f,r=0)=>[x+f*u-(r+bias)*v,y+f*v+(r+bias)*u];
  segment(loc(9),loc(n-26),c,4.8);
  add('<polygon points="'+[loc(n-17),loc(n-33,7.5),loc(n-33,-7.5)].map(p=>p.join(',')).join(' ')+
      '" fill="'+c+'"/>');
}
const at=(a,b,s)=>([x,y])=>[a+s*(x-R[0]),b-s*(y-R[1])];
add('<rect width="1040" height="418" fill="'+white+'"/>');
add('<rect x="1" y="1" width="371" height="416" rx="12" fill="'+ground+'"/>');
label(185,38,'One jump from R',26,ink,700);
label(185,67,'112 positions to check',20,slate,500);
const origin=at(180,230,20);
const [c,r,j,h]=[C,R,J,H].map(origin);
circle(r,120,white,'#849fa3',2);
let n=0;
for(let a=-6;a<=6;a++)for(let b=-6;b<=6;b++){
  if(!a&&!b || a*a+b*b>36)continue;
  n++;
  const p=[R[0]+a,R[1]+b];
  if(neighbours.some(q=>same(p,q)))continue;
  circle(origin(p),3.3,light);
}
assert.equal(n,112);
segment(c,r,slate,3.7);
segment(r,j,slate,3.7);
segment(j,c,sea,4);
point(r,'R',gold);point(j,'J');point(c,'C');point(h,'H',slate);
label(185,391,'Two primes in reach.',21,ink,600);

const middle=at(529,307,30);
label(535,38,cycle+' walks',26,ink,700);
label(535,67,'Back to C',20,slate,500);
const [c1,r1]=[C,R].map(middle);
arrow(c1,r1,rust,8);arrow(r1,c1,rust,8);
point(c1,'C');point(r1,'R',gold);
label(535,391,'Stay at C.',22,sea,700);
segment([692,22],[692,398],line,1.5);
const right=at(785,307,30);
const [c2,r2,j2,h2]=[C,R,J,H].map(right);
label(863,38,through+' walks',26,ink,700);
label(863,67,'No prime repeated',20,slate,500);
arrow(c2,r2);arrow(r2,j2);arrow(j2,h2);
arrow(c2,h2,sea);
point(c2,'C');point(r2,'R',gold);point(j2,'J');point(h2,'H');
label(863,391,'Jump from C to H.',22,sea,700);

const svg='<svg xmlns="http://www.w3.org/2000/svg" width="1040" height="418" viewBox="0 0 1040 418" '+
  'font-family="Arial, Helvetica, sans-serif" role="img" aria-labelledby="title desc">\n'+
  '<title id="title">Meet me at the first prime of port six</title>\n'+
  '<desc id="desc">Only two primes, C and J, lie within reach of R. They are within reach of one another. '+
  'Forty of the 56 shortest walks required to visit R go from C to R and back to C. '+
  'The other sixteen go from C to R to J to H. C can reach H directly.</desc>\n'+
  body.join('\n')+'\n</svg>\n';
writeFileSync(new URL('meeting.svg',import.meta.url),svg);
