// Source-grounded mathematical illustrations and encoding checks, not CUDA execution.
// Run from any directory: node paper/figures/build-module324-report.mjs
import fs from 'node:fs';
import assert from 'node:assert/strict';

const fixture={K:36,S:24,C:6,ta:2400,tb:1000008,rin:1000008,rout:1000200};
const {K,S,C,ta,tb,rin,rout}=fixture,h=S+2*C+1;
const trial=n=>{if(n<2)return false;if(n%2===0)return n===2;for(let d=3;d*d<=n;d+=2)if(n%d===0)return false;return true;};
// Independent primality oracle, using Eratosthenes-generated prime divisors.
const lim=Math.floor(Math.sqrt((ta+S+C)**2+(tb+S+C)**2)),sieve=new Uint8Array(lim+1),divisors=[];
for(let p=2;p<=lim;p++)if(!sieve[p]){divisors.push(p);if(p*p<=lim)for(let j=p*p;j<=lim;j+=p)sieve[j]=1;}
const oracle=n=>{if(n<2)return false;for(const p of divisors){if(p*p>n)break;if(n%p===0)return n===p;}return true;};
const points=[];
for(let y=0;y<h;y++)for(let x=0;x<h;x++){
  const a=ta-C+x,b=tb-C+y,n=a*a+b*b,prime=trial(n);assert.equal(prime,oracle(n));
  if(prime&&a>=0&&a<=b&&n>=rin*rin&&n<=rout*rout)points.push({a,b,n,x,y,i:points.length});
}
assert.equal(points.length,50);
const d2=(p,q)=>(p.a-q.a)**2+(p.b-q.b)**2;
const faceNames=['bottom','top','left','right'];
const inFace=(p,f)=>Math.abs(f===0?p.b-tb:f===1?p.b-tb-S:f===2?p.a-ta:p.a-ta-S)<=C;
const forest=[];
function components(ps,save=false){
  const seen=new Set(),groups=[];
  for(let j=0;j<ps.length;j++)if(!seen.has(j)){
    const q=[j];seen.add(j);
    for(const i of q)for(let k=0;k<ps.length;k++)if(!seen.has(k)&&d2(ps[i],ps[k])<=K){seen.add(k);q.push(k);if(save)forest.push([ps[i].i,ps[k].i]);}
    groups.push(q.map(i=>ps[i]));
  }
  return groups;
}
const groups=components(points,true),roots=points.map(()=>-1);
groups.forEach(g=>g.forEach(p=>roots[p.i]=Math.min(...g.map(q=>q.i))));
assert.deepEqual(groups.map(g=>g.length),[49,1]);
const uf=points.map(p=>p.i),find=i=>{while(uf[i]!==i)i=uf[i];return i;};
for(let i=0;i<points.length;i++)for(let j=i+1;j<points.length;j++)if(d2(points[i],points[j])<=K){const x=find(i),y=find(j);uf[Math.max(x,y)]=Math.min(x,y);}
assert.deepEqual(points.map(p=>find(p.i)),roots);
const ports=faceNames.map((_,f)=>{
  const order=(p,q)=>f<2?p.a-q.a||p.b-q.b:p.b-q.b||p.a-q.a;
  return components(points.filter(p=>inFace(p,f))).map(g=>g.sort(order)).sort((g,q)=>order(g[0],q[0]));
});
const exactBits=(n,ri,ro,k)=>{
  n=BigInt(n);ri=BigInt(ri);ro=BigInt(ro);k=BigInt(k);
  const test=r=>{const e=n-r*r-k;return e*e<=4n*r*r*k;};
  return (n>=ri*ri&&test(ri)?1:0)|(n<=ro*ro&&test(ro)?2:0);
};
const marks=points.map(p=>exactBits(p.n,rin,rout,K));
for(const p of points)assert.equal(marks[p.i],(p.n<=(rin+6)**2?1:0)|(p.n>=(rout-6)**2?2:0));
const visible=points.map(p=>faceNames.some((_,f)=>inFace(p,f)));
const faceRoots=ports.map(ps=>ps.map(g=>{const root=roots[g[0].i];assert(g.every(p=>roots[p.i]===root));return root;}));

// Model the K4 two-pass visibility/remap, then abstract face/flag packing.
function encode(rawRoots,bits,onStrip,orderedRoots,priorInvalid=false){
  const bytes=new Uint8Array(256),invalid=()=>{bytes.fill(0);bytes[228]=1;return {bytes,invalid:true};};
  if(priorInvalid)return invalid();
  const kept=new Set();rawRoots.forEach((r,i)=>{if(bits[i]||onStrip[i])kept.add(r);});
  const labels=new Map();
  for(const r of rawRoots)if(kept.has(r)&&!labels.has(r)){if(labels.size===128)return invalid();labels.set(r,labels.size+1);}
  const groupBits=Array(labels.size).fill(0);
  rawRoots.forEach((r,i)=>{if(labels.has(r))groupBits[labels.get(r)-1]|=bits[i];});
  if(orderedRoots.some(f=>f.length>255)||orderedRoots.reduce((n,f)=>n+f.length,0)>192)return invalid();
  let offset=4;
  orderedRoots.forEach((face,f)=>{bytes[f]=face.length;for(const r of face){assert(labels.has(r));bytes[offset++]=labels.get(r);}});
  groupBits.forEach((b,g)=>{if(b&1)bytes[196+(g>>3)]|=1<<(g&7);if(b&2)bytes[212+(g>>3)]|=1<<(g&7);});
  if(!rawRoots.length)bytes[228]=2;
  return {bytes,labels,groupBits,invalid:false};
}
// Independent decoder uses count slicing and integer division, not encode's masks.
function decode(bytes){
  assert.equal(bytes.length,256);
  const counts=Array.from(bytes.slice(0,4)),lists=[];let offset=4;
  for(const n of counts){lists.push(Array.from(bytes.slice(offset,offset+n)));offset+=n;}
  const flags=Array.from({length:128},(_,g)=>((Math.floor(bytes[196+Math.floor(g/8)]/2**(g%8))%2)?1:0)|((Math.floor(bytes[212+Math.floor(g/8)]/2**(g%8))%2)?2:0));
  return {counts,lists,flags,status:bytes[228],reserved:Array.from(bytes.slice(229)),tail:Array.from(bytes.slice(offset,196))};
}
const record=encode(roots,marks,visible,faceRoots),decoded=decode(record.bytes);
assert.deepEqual([...record.labels],[[0,1],[5,2]]);
assert.deepEqual(decoded.lists,[[1,2,1],[1],[1,1],[1,1]]);
assert.deepEqual(decoded.counts,[3,1,2,2]);assert.deepEqual(record.groupBits,[1,1]);
assert.equal(record.bytes[196],3);assert(record.bytes.slice(197,228).every(x=>x===0));
assert(decoded.tail.every(x=>x===0));assert(decoded.reserved.every(x=>x===0));
assert(points.filter(p=>inFace(p,1)).every(p=>!(marks[p.i]&1)));

// Visibility is determined for the whole component before first-appearance order.
const synthetic=encode([7,2,7,9,11],[0,2,1,1,0],[false,true,false,false,false],[[2],[],[],[]]);
assert.deepEqual([...synthetic.labels],[[7,1],[2,2],[9,3]]); // both 7 and 9 are marked/portless
assert.deepEqual(synthetic.groupBits,[1,2,1]);assert.deepEqual(decode(synthetic.bytes).lists,[[2],[],[],[]]);
// Port-based consumption sees only label2, not stored portless labels1 and3.
assert.deepEqual([...new Set(decode(synthetic.bytes).lists.flat())],[2]);
assert.equal(synthetic.bytes[196],5);assert.equal(synthetic.bytes[212],2);
const empty=encode([],[],[],[[],[],[],[]]);assert.equal(empty.bytes[228],2);
const omitted=encode([0],[0],[false],[[],[],[],[]]);assert(omitted.bytes.every(x=>x===0));
const portless=encode([0],[1],[false],[[],[],[],[]]);assert.equal(portless.bytes[196],1);assert.equal(portless.bytes[228],0);
// Mark accumulation across a whole group and independent I/O mask bit boundaries.
const folded=encode([0,0,0],[1,2,0],[true,false,false],[[0],[],[],[]]);assert.equal(folded.groupBits[0],3);
const ids=Array.from({length:128},(_,i)=>i),capacity=encode(ids,ids.map(i=>1+(i%3)),ids.map(()=>true),[ids,...Array.from({length:2},()=>[]),Array(64).fill(127)]);
assert(!capacity.invalid);assert.equal(decode(capacity.bytes).lists.flat().length,192);
assert.deepEqual(decode(capacity.bytes).flags,ids.map(i=>1+(i%3)));
assert.equal(capacity.bytes[4+127],128); // label128 is represented, not a sentinel
const excessGroups=encode([...ids,128],Array(129).fill(1),Array(129).fill(false),[[],[],[],[]]);
const excessPorts=encode([0],[0],[true],[Array(193).fill(0),[],[],[]]);
for(const fail of [excessGroups,excessPorts,encode([],[],[],[[],[],[],[]],true)]){assert(fail.invalid);assert.equal(fail.bytes[228],1);assert(fail.bytes.every((b,i)=>i===228||b===0));}
let roundtrips=0;
for(let g=1;g<=128;g++){
  const rs=Array.from({length:g},(_,i)=>i),bs=rs.map(i=>(i+g)%4),ls=[rs,[],[],[]],e=encode(rs,bs,rs.map(()=>true),ls),d=decode(e.bytes);
  assert.deepEqual(d.lists[0],rs.map(i=>i+1));assert.deepEqual(d.flags.slice(0,g),bs);assert(d.flags.slice(g).every(x=>x===0));roundtrips++;
}
// Exact radial checks against rational enclosures of sqrt(K), including K40.
const isqrt=n=>{let lo=0n,hi=n+1n;while(hi-lo>1n){const mid=(lo+hi)/2n;if(mid*mid<=n)lo=mid;else hi=mid;}return lo;};
const scale=10n**15n;let radialChecks=0,prefilterChecks=0;
for(const k of [36n,40n])for(const r of [101n,1000008n,80000000n,1000000000n]){
  const root=isqrt(k*scale*scale),ceil=root*root===k*scale*scale?root:root+1n;
  const exactRoot=isqrt(4n*r*r*k),upper=r*r+k+exactRoot,lower=r*r+k-exactRoot;
  for(const center of [r*r,upper,lower])for(let d=-8n;d<=8n;d++){
    const n=center+d,e=n-r*r-k,squared=e*e<=4n*r*r*k;
    const prefilter=2n*r*(isqrt(k)+(isqrt(k)**2n===k?0n:1n))+1n;
    if(squared)assert((e<0n?-e:e)<=prefilter);prefilterChecks++;
    if(n>=r*r){const l=n*scale*scale<=(r*scale+root)**2n,u=n*scale*scale<=(r*scale+ceil)**2n;assert.equal(l,u);assert.equal(squared,l);radialChecks++;}
    if(n<=r*r){const l=n*scale*scale>=(r*scale-root)**2n,u=n*scale*scale>=(r*scale-ceil)**2n;assert.equal(l,u);assert.equal(squared,l);radialChecks++;}
  }
}


const ink='#172F40',teal='#08776B',blue='#285C9D',red='#BC5029',grey='#627684',rule='#D8E1E6';
const escapeText=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;');
const text=(x,y,s,size=20,color=ink,align='start',weight=400)=>
  `<text x="${x}" y="${y}" fill="${color}" font-size="${size}" text-anchor="${align}" font-weight="${weight}">${escapeText(s)}</text>\n`;
const head=(x,y,s)=>text(x,y,s,23,ink,'start',700);
const center=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const rect=(x,y,w,h,fill,stroke='none',sw=1,attr='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" ${attr}/>\n`;
const line=(x,y,u,v,color=rule,sw=1.4,attr='')=>
  `<path d="M${x},${y} L${u},${v}" fill="none" stroke="${color}" stroke-width="${sw}" ${attr}/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=1)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;
function save(file,title,desc,height,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${height}" viewBox="0 0 940 ${height}" role="img" aria-labelledby="title desc">
<title id="title">${escapeText(title)}</title><desc id="desc">${escapeText(desc)}</desc>
<defs><pattern id="hatch" width="8" height="8" patternUnits="userSpaceOnUse"><path d="M-1 1L1 -1M0 8L8 0M7 9L9 7" stroke="#BBCAD2" stroke-width="1.3"/></pattern></defs>
${rect(0,0,940,height,'white')}<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body}</g></svg>\n`;
  assert(!/NaN|undefined|Infinity/.test(svg));
  fs.writeFileSync(new URL(file+'.svg',import.meta.url),svg);
}

// Compute the inner collar in the lattice coordinates of the halo.
const x0=20,y0=60,z=11,side=(h-1)*z;
const pos=p=>[x0+p.x*z,y0+side-p.y*z];
const arc=r=>Array.from({length:h},(_,x)=>pos({x,y:Math.sqrt(r*r-(ta-C+x)**2)-tb+C}));
const inner=arc(rin),limit=arc(rin+Math.sqrt(K));
const polygon=(points,fill)=>`<polygon points="${points.join(' ')}" fill="${fill}"/>\n`;
const groupColor=label=>label===1?blue:red;
const groupShape=(x,y,label)=>label===1?dot(x,y,5,blue,'white',1):
  polygon([[x,y-6],[x+6,y],[x,y+6],[x-6,y]],red);
const faceTitle=f=>f[0].toUpperCase()+f.slice(1);
const cols=[505,610,716,826,899];
let marksArt=head(20,28,'50 primes in the halo')+head(463,28,'Marks by halo group');
marksArt+=rect(x0,y0,side,2*C*z,'#E3EDF9');
marksArt+=polygon([...limit,...inner.slice().reverse()],'#CFEBE2');
marksArt+=polygon([...inner,[x0+side,y0+side],[x0,y0+side]],'url(#hatch)');
marksArt+=rect(x0,y0,side,side,'none',grey,1.6,'stroke-dasharray="6 5"');
marksArt+=rect(x0+C*z,y0+C*z,S*z,S*z,'none',ink,2);
for(const [i,j] of forest)marksArt+=line(...pos(points[i]),...pos(points[j]),'#769BBD',2.3);
for(const p of points){
  const [x,y]=pos(p),label=record.labels.get(roots[p.i]);
  if(marks[p.i]&1)marksArt+=dot(x,y,9,'white',teal,2.7);
  marksArt+=groupShape(x,y,label);
}
['Root','Primes','Label','I','O'].forEach((s,j)=>marksArt+=center(cols[j],74,s,19,ink,700));
marksArt+=line(460,86,928,86,grey);
groups.forEach((g,i)=>{
  const root=roots[g[0].i],label=record.labels.get(root),bits=record.groupBits[label-1],y=119+45*i;
  marksArt+=groupShape(cols[2]-17,y-7,label);
  [root,g.length,label,bits&1,bits>>1].forEach((v,j)=>{
    const color=j===2?groupColor(label):j===3?teal:ink;
    marksArt+=center(cols[j]+(j===2?6:0),y,v,21,color,j>=2?700:400);
  });
  marksArt+=line(460,y+12,928,y+12);
});
marksArt+=head(463,222,'Ordered port labels');
faceNames.forEach((name,i)=>{
  const y=264+i*39;
  if(i===1)marksArt+=rect(460,y-26,468,36,'#E3EDF9');
  marksArt+=text(472,y,faceTitle(name),20,ink,'start',i===1?700:400);
  decoded.lists[i].forEach((v,j)=>marksArt+=center(626+49*j,y,v,21,groupColor(v),700));
  if(i===1)marksArt+=text(713,y,'Group 1 carries I',20,teal,'start',700);
});
marksArt+=rect(463,423,21,18,'#E3EDF9',grey)+text(499,439,'Top strip has no inner-collar primes',20);
marksArt+=dot(474,472,9,'white',teal,2.7)+text(499,479,'Inner-collar prime',20);
marksArt+=center(218,488,'Solid tile boundary and dashed halo',19);
save('module324-marks','The top port inherits a collar mark','The top strip has no inner-collar prime. Its single port belongs to the 49-prime group, which contains a marked prime elsewhere. The isolated prime also meets the inner collar.',502,marksArt);

// Arrows trace two bottom-face entries through the local label lookup.
const portCount=decoded.lists.flat().length;
assert.equal(decoded.lists.flat().filter(label=>label===1).length,7);
assert.equal(decoded.status,0);
const hexByte=n=>n.toString(16).padStart(2,'0').toUpperCase();
let pack=head(12,28,'Port positions')+head(478,28,'Group labels and collar bits');
const cx=[160,225,290],row=117;
cx.forEach((x,i)=>pack+=center(x,71,i+1,19,grey,700));
const col=[530,672,781,882];
['Label','Bit index','I','O'].forEach((s,i)=>pack+=center(col[i],71,s,19,ink,700));
pack+=line(12,82,320,82,grey)+line(478,82,928,82,grey);
faceNames.forEach((name,i)=>{
  const y=row+i*53;
  pack+=text(12,y+7,faceTitle(name),20);
  decoded.lists[i].forEach((v,j)=>{
    pack+=rect(cx[j]-23,y-19,46,38,v===1?'#E3EDF9':'#FBE8DE');
    pack+=center(cx[j],y+8,v,23,groupColor(v),700);
  });
});
for(const [i,bits] of record.groupBits.entries()){
  const label=i+1,y=row+i*86,color=groupColor(label);
  const path=i?`M225 139 V150 H394 V${y} H492`:`M317 ${y} H492`;
  pack+=`<path d="${path}" stroke="${color}" stroke-width="2.7" fill="none"/>`;
  pack+=polygon([[492,y-6],[504,y],[492,y+6]],color);
  [label,i,bits&1,bits>>1].forEach((v,j)=>{
    pack+=center(col[j],y+8,v,23,[color,ink,teal,blue][j],700);
  });
  pack+=line(478,y+30,928,y+30);
}
pack+=text(478,273,'First I byte',20)+text(627,273,record.bytes[196].toString(2).padStart(8,'0')+'  =  0x'+hexByte(record.bytes[196]),22,teal,'start',700);
pack+=text(478,307,'All 128 outer bits are zero.',20);
pack+=line(12,335,928,335,grey);
pack+=head(12,375,'256-byte report')+text(928,375,'Schematic field widths',19,grey,'end');
const fields=[['Face counts',4,154,rule],['Port labels',192,241,'#E3EDF9'],['I mask',16,123,'#CFEBE2'],['O mask',16,123,'#D3E5FB'],['Status',1,111,rule],['Reserved',27,164,rule]];
assert.equal(fields.reduce((sum,[,n])=>sum+n,0),record.bytes.length);
let x=12;
for(const [name,bytes,width,fill] of fields){
  pack+=rect(x,395,width,78,fill,'white',2);
  pack+=center(x+width/2,425,name,19)+center(x+width/2,455,bytes+' B',21,ink,700);
  x+=width;
}
pack+=text(12,512,`${portCount} of 192 ports used     ·     ${record.labels.size} of 128 groups used     ·     Status 0x${hexByte(decoded.status)} (valid, nonempty)`,20);
save('module324-packing','Eight ports use two pairs of marks','Bottom port 3 addresses label 1 and bottom port 2 addresses label 2. The inner mask has bits 0 and 1 set. Unused entries and reserved bytes are zero.',530,pack);
console.log({primes:points.length,faceLists:decoded.lists,inner:marks.filter(m=>m&1).length,groupBits:record.groupBits,roundtrips,radialChecks,prefilterChecks});
