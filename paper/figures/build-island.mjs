// Rebuild with Node 22 or newer from the release checkout.
//   node paper/figures/build-island.mjs
// This script checks the two walks against the cut and recomputes the local
// example. See verification/island/check_cut.cpp for the entire boundary.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import {gunzipSync,deflateSync,crc32} from 'node:zlib';
import {prime,norm,dist} from './last-jump-points.mjs';
import {ink,gray,red,blue,path,line,box,dot,mid,text,write} from './build.mjs';
const get = file => fs.readFileSync(new URL(file, import.meta.url));
const sha = bytes => createHash('sha256').update(bytes).digest('hex');
const cut=get('../../verification/island/island.cut');
assert.equal(sha(cut),'57a96cb69818be2548144b3b4622de814bc79b08cc9ea4db8128d33bbb75d5e3');
const report=JSON.parse(get('../../verification/island/checked.json'));
const R=66869528, seed=[40589,66869520], S=36;
const xMin=0, xMax=107864, yMin=66845892, yMax=66960014;
const width=xMax-xMin+1, height=yMax-yMin+1;

// An upward ray from a lattice point crosses segments between cell corners.
// In the packet corner coordinates are displaced by (+1/2,+1/2) from the
// plane. An east/west move toggles one integer column at the encoded height.
const columns=Array.from({length:width},()=>[]);
const headerEnd=cut.indexOf(10)+1;
const [tag,...rest]=cut.toString('ascii',0,headerEnd-1).split(' ');
assert.equal(tag,'gaussian-cut-v1');
const [x0,y0,steps]=rest.map(Number);
assert.equal(cut.length,headerEnd+Math.ceil(steps/4));
let x=x0,y=y0,events=0,intervals=0,area=0;
for(let h=0;h<steps;h++){
  const d=cut[headerEnd+(h>>2)]>>((h&3)*2)&3;
  if(d&1) y+=d===1?1:-1;
  else {
    const next=x+(d===0?1:-1);
    columns[Math.min(x,next)].push(y);
    x=next;
    events++;
  }
}
assert.deepEqual([x,y],[x0,y0]);
for (const col of columns){
  col.sort((a,b)=>a-b);
  let k=0;
  for(const q of col) if(k && col[k-1]===q) --k; else col[k++]=q;
  col.length=k;
  assert.equal(k%2,0);
  intervals+=k/2;
  for(let j=0;j<k;j+=2){
    assert(yMin<=col[j] && col[j]<col[j+1] && col[j+1]<=yMax+1);
    area+=col[j+1]-col[j];
  }
}
assert.deepEqual([steps,events,intervals,area],[3367064,1659806,829875,5391421281]);
assert.deepEqual([report.outline_steps,report.horizontal_events,report.intervals,report.area],[steps,events,intervals,area]);
assert.deepEqual([report.x_min,report.x_max,report.y_min,report.y_max],[xMin,xMax,yMin,yMax]);
assert.deepEqual([report.seed,report.k_sq,report.result],[seed,S,'SEPARATED']);
function inside([a,b]){
  const col=columns[a];
  if(!col)return false;
  for(let i=0;i<col.length;i++) if(col[i]>b)return i%2===1;
  return false;
}
assert(inside(seed)&&!inside([0,0])&&!inside([1,1]));

const evidence='../evidence/release/measurements/';
const records=JSON.parse(get(evidence+'records.json')).probe.rows;
function readWalk(w,n,hash,end,inward){
  const matches=records.filter(r=>r.id==='edge36-w'+w);
  assert.equal(matches.length,1);
  assert.equal(matches[0].original_sha256['span-cert.json'],hash);
  const bytes=gunzipSync(get(evidence+hash+'.path.gz'));
  assert.equal(sha(bytes),hash);
  const {path,r_inner,r_outer,k_sq,region}=JSON.parse(bytes);
  assert.deepEqual([r_inner,r_outer,k_sq,region],[R,R+w,S,'full-octant']);
  const walk=path.map(({a,b})=>[a,b]);
  assert.equal(walk.length,n);
  assert.equal(new Set(walk.map(String)).size,n);
  assert.deepEqual(walk[0],seed);
  assert.deepEqual(walk.at(-1),end);
  assert(norm(seed)<=(R+6)**2 && norm(end)>=(R+w-6)**2);
  let reversals=0;
  for (const [i,p] of walk.entries()){
    const q=norm(p);
    assert(p.every(Number.isSafeInteger) && p[0]>0 && p[0]<=p[1]);
    assert(Number.isSafeInteger(q) && R**2<=q && q<=(R+w)**2 && norm(seed)<=q);
    assert(inside(p));
    if(i){
      assert(dist(p,walk[i-1])<=S);
      if(q<norm(walk[i-1]))++reversals;
    }
  }
  assert.equal(reversals,inward);
  return walk;
}
const short=readWalk(32768,42908,'a3952f22de7cd0d5a42427bb5037976f2b9f9cdc85529c8c1754ffbca2842146',[836,66902291],18005);
const long=readWalk(65536,62636,'85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779',[4747,66935058],23578);
const prefix=short.findIndex((p,i)=>dist(p,long[i])!==0);
assert.equal(prefix,42878);
assert.deepEqual(short[prefix-1],[892,66902183]);
assert.equal(new Set([...short,...long].map(String)).size,short.length+long.length-prefix);
console.log('Verified cut area and all', short.length+long.length-prefix,'distinct path sites inside.');

// Confirm primality once for each distinct norm. Each walk stays in the
// strict interior of the octant, so the rational-axis rule never arises.
const norms=new Set([...short,...long].map(norm));
for(const n of norms)assert(prime(n));
const add=([a,b],[u,v])=>[a+u,b+v];
// An off-walk example on the east side. Look left by six units for a
// prime in the set. Look right by six and up by two for the nearest prime
// outside it. We need no assertion about P's component.
const P=[78919,66888840], Q=add(P,[6,2]), L=add(P,[-6,0]);
const local=[];
for(let v=-8;v<=8;v++)for(let u=-8;u<=8;u++){
  const p=add(P,[u,v]);
  assert(p[0]>0 && p[0]<p[1] && Number.isSafeInteger(norm(p)));
  local.push({u,v,p,prime:prime(norm(p)),inCut:inside(p),d2:u*u+v*v});
}
assert(inside(P)&&prime(norm(P)));
assert(!long.some(p=>dist(P,p)===0) && !short.some(p=>dist(P,p)===0));
const across=local.filter(d=>!d.inCut&&d.d2<=S);
assert.equal(across.length,66);
assert(across.every(d=>!d.prime));
assert.deepEqual(local.filter(d=>d.prime&&d.d2>0&&d.d2<=S).map(d=>d.p),[L]);
// The window [-8,8]² contains every possible landing no farther than Q.
assert.equal(dist(P,Q),40);
assert.deepEqual(local.filter(d=>d.prime&&!d.inCut&&d.d2<=40).map(d=>d.p),[Q]);
console.log('From P one prime in reach,',across.length,'sites across in reach, nearest exterior prime',Q);

// Indexed PNG for the overview. Each pixel represents N by N unit cells.
// Accumulate the exact occupancy, then quantize only the displayed tint.
const uint=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b};
function chunk(tag,...bytes){
  const data=Buffer.concat([Buffer.from(tag),...bytes]);
  return Buffer.concat([uint(data.length-4),data,uint(crc32(data))]);
}
const levels=32,water=[172,204,219];
function shade(fraction){
  return water.map(k=>Math.round(255-(255-k)*fraction));
}
function paint(N){
  const w=Math.ceil(width/N), h=Math.ceil(height/N);
  const pixels=new Uint32Array(w*h);
  for(let a=xMin;a<=xMax;a++){
    const i=Math.floor((a-xMin)/N), ys=columns[a];
    for(let j=0;j<ys.length;j+=2){
      const top=ys[j+1]-yMin;
      let b=ys[j]-yMin;
      while(b<top){
        const row=Math.floor(b/N);
        const next=Math.min(top,(row+1)*N);
        pixels[(h-row-1)*w+i]+=next-b;
        b=next;
      }
    }
  }
  assert.equal(pixels.reduce((a,b)=>a+b),area);
  const rows=Buffer.alloc(h*(w+1));
  for(let q=0;q<pixels.length;q++){
    assert(pixels[q]<=N*N);
    rows[q+Math.floor(q/w)+1]=Math.round(levels*pixels[q]/(N*N));
  }
  const palette=Buffer.from(Array.from({length:levels+1},(_,i)=>shade(i/levels)).flat());
  const png=Buffer.concat([
    Buffer.from('89504e470d0a1a0a','hex'),
    chunk('IHDR',uint(w),uint(h),Buffer.from([8,3,0,0,0])),
    chunk('PLTE',palette),chunk('IDAT',deflateSync(rows,{level:9})),chunk('IEND')
  ]);
  return {png,w,h};
}


// Same scale for a and b in both panels. Plot every displacement on the
// long walk, preserving the order in the sealed certificate.
const N=64, {png,w,h}=paint(N);
const d=0.0038, xL=28, yT=46;
const loc=([a,b])=>[xL+(a-xMin+.5)*d,yT+(yMin+h*N-.5-b)*d];
const route=long.slice(1).map(([a,b],i)=>[a-long[i][0],b-long[i][1]].join(' ')).join(' ').replaceAll(' -','-');
const start=loc(seed),end=loc(long.at(-1)),[xp,yp]=loc(P);
const waterColor='rgb('+water+')',teal='#00675D',rule='#8AA2AE';
let s=text(4,24,'62,636 primes on one walk',22,ink,'start',700);
s+=`<image xmlns:xlink="http://www.w3.org/1999/xlink" x="${xL}" y="${yT}" width="${d*N*w}" height="${d*N*h}" preserveAspectRatio="none" xlink:href="data:image/png;base64,${png.toString('base64')}"/>`;
// The shell boundaries look horizontal here. Over the width of the
// picture their sagitta is under 0.36 drawing units. Sample the circles.
const radii=[R,R+65536];
const stop=449,aStop=(stop-xL)/d-.5;
for(const r of radii){
  const arc=Array.from({length:65},(_,i)=>{
    const a=i*aStop/64;
    return loc([a,Math.sqrt((r-a)*(r+a))]).map(q=>+q.toFixed(3));
  });
  s+=path('M'+arc.join('L'),gray,1.45,'7 6');
}
const [lo,hi]=radii.map(r=>loc([aStop,Math.sqrt((r-aStop)*(r+aStop))])[1]);
const center=(lo+hi)/2;
s+=path(`M${stop-5} ${lo}h10 m-5 0 V${center+63} M${stop-5} ${hi}h10 m-5 0 V${center-63}`,ink,1.6);
s+=`<g transform="translate(${stop},${center}) rotate(-90)">`+mid(0,7,'W = 65,536',20,ink,700)+'</g>';
s+=`<g transform="translate(${start}) scale(${d},-${d})">`
  +path('M0 0l'+route,teal,3.1/d)+'</g>';
s+=path(`M${xL} ${yT} l-6 10m6 -10l6 10m-6 -10V478 l-6 -10 m6 10 l6 -10`,gray,1.7);
s+=path(`M${xL} 435 h42 l-8 -5 m8 5 l-8 5`,gray,1.7)+mid(83,441,'a',19,ink,700);
s+=mid(10,77,'b',19,ink,700)+text(xL+10,476,'towards 0',19);
s+=path(`M326 59 v10 m0 -5 h${20000*d} m0 -5 v10`,ink,2.2)+mid(364,93,'20,000',19);
s+=dot(start,6.5,teal,'white',2.5)+dot(end,6.5,teal,'white',2.5);
s+=text(start[0]+14,start[1]-8,'A',22,teal,'start',700);
s+=path(`M${end[0]+6} ${end[1]}l16 -12`,teal,1.5)+text(end[0]+28,end[1]-9,'End',20,teal,'start',700);
s+=dot([xp,yp],10.5,'none','white',5)+dot([xp,yp],10.5,'none',red,2.5)+dot([xp,yp],3,ink);
s+=line([xp+11,yp],[xp+34,yp],red,1.8)+text(xp+40,yp+7,'P',21,red,'start',700);
s+=box(6,502,31,20,waterColor)+text(48,519,'Inside',20);
s+=line([128,512],[158,512],teal,3.7)+text(169,519,'Walk from A',20,teal);
s+=line([300,512],[332,512],gray,1.8,'7 6')+text(340,519,'Shell radii',20);
s+=text(6,554,'The walk is inside. The origin is outside.',20,ink,'start',700);

const cx=717,cy=262,unit=25.4,side=17*unit;
const zoom=(u,v)=>[cx+u*unit,cy-v*unit];
const cross=([x,y],r,c,sw)=>path(`M${x-r} ${y-r}l${2*r} ${2*r}m0 -${2*r}l-${2*r} ${2*r}`,c,sw);
const edge=[],fill=[];
for(const {u,v,p,inCut} of local){
  const [x,y]=zoom(u-.5,v+.5);
  if(inCut)fill.push(`M${x} ${y}h${unit}v${unit}h-${unit}Z`);
  if(u<8&&inCut!==inside(add(p,[1,0])))edge.push(`M${x+unit} ${y}v${unit}`);
  if(v<8&&inCut!==inside(add(p,[0,1])))edge.push(`M${x} ${y}h${unit}`);
}
s+=text(cx-side/2,24,'Can we jump out from P?',22,ink,'start',700);
s+=path(fill.join(''),'none',0,'',waterColor)+path(edge.join(''),blue,2.6);
s+=path(`M${zoom(-8.5,-8.5)} h${side} v-${side} h-${side}Z`,rule,1.2);
s+=dot(zoom(0,0),6*unit,'none',ink,1.8);
s+=line(zoom(-6,0),zoom(0,0),teal,3.2)+line(zoom(0,0),zoom(6,2),red,2.2,'6 7');
s+=path(`M${zoom(6.35,2)} h9 m-4.5 0v${2*unit} m-4.5 0h9`,red,1.6);
s+=mid(...zoom(7.49,.75),'2',19,red,700);
for(const {u,v,prime,inCut,d2} of local){
  const p=zoom(u,v);
  if(prime)s+=dot(p,d2===0?8:5.7,ink,'white',1.5);
  else if(!inCut&&d2<=36)s+=dot(p,u===3&&v===1?8.6:6.1,'white')+cross(p,3.6,red,2.2);
  else s+=dot(p,1.8,'#7B929D');
}
s+=mid(...zoom(-.49,.35),'P',20,ink,700)+mid(...zoom(6.52,2.26),'Q',20,ink,700);
s+=mid(...zoom(-2.5,.22),'6',19,teal,700);
s+=dot([510,512],6.5,ink)+text(526,519,'Prime',20);
s+=cross([614,512],4.5,red,2.8)+text(630,519,'66 sites across, all composite',19,red,'start',700);
s+=text(501,554,'Q is closest across',20)+text(738,554,'6² + 2² = 40 > 36',20,ink,'start',700);

write('island.svg',940,566,'A long walk inside a verified cut',
 'The green walk crosses a shell of width 65,536 from A, entirely inside the shaded set. The dashed arcs mark the shell radii. The endpoints lie within six units of them, less than 0.023 drawing units here. The origin is outside. The axes increase rightwards and upwards. The example P on the eastern edge is a separate prime. Within six units of P there is one prime, six units to the left. All 66 reachable lattice sites across the cut are composite. The nearest prime across, Q, is six units to the right and two up.',s);
