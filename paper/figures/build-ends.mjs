// Draw the two K=40 experiments directly from the last primes and the 64 reports.
// The small component is reconstructed from W, independently of the scans.
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {ink,green,blue,red,gray,text,mid,path,dot,line,box,write} from './build.mjs';
import {sq,passes} from './last-four.mjs';

const root=new URL('../../verification/',import.meta.url);
const read=f=>readFileSync(new URL(f,root));
const digest=raw=>createHash('sha256').update(raw).digest('hex');
const J=[98423873,849525442], W=[-8,0], C=[-34,-26], B=[2,-14];
const T=[[0,-10],[-3,-5],[0,0]], L=[[7,-11],[11,-7],[14,-2]];
const H=[L[0],L[1],[17,-9],[20,-4]];
const raw=read('direct-walk/far40.json');
assert.equal(digest(raw),'df4a443c64b645c498b8c1c491141a06d77c636a0c5cb183589cde7b9f9bfe81');
assert.deepEqual(JSON.parse(raw).path.slice(-4).map(({a,b})=>[a-J[0],b-J[1]]),[B,...T]);
const norm=([x,y])=>BigInt(x+J[0])**2n+BigInt(y+J[1])**2n;
const prime=p=>norm(p)%2n===1n && passes(norm(p));
const width=p=>Math.sqrt(Number(norm(p)))+Math.sqrt(40)-855000001;
for(const seq of [T,L,H]){
  for(let i=0;i<seq.length;i++){
    assert(prime(seq[i])&&sq(i?seq[i-1]:B,seq[i])<=40);
  }
}
const key=p=>p.join();
const pale='#d5e1e5';
const label=(n)=>n.toString().replace(/\B(?=(\d{3})+(?!\d))/g,',');
function branch(map, big){
  let s='';
  for(const [c,seq] of [[green,[B,...T]],[ink,[B,...L.slice(0,2)]],
                        [blue,L.slice(1)],[red,H.slice(1)]]){
    for(let i=1;i<seq.length;i++)s+=line(map(seq[i-1]),map(seq[i]),c,big?4.8:3.5);
    for(const p of seq.slice(1,-1))s+=dot(map(p),big?6.4:4.5,c,'white',1.3);
  }
  for(const [p,c] of [[B,ink],[L[1],ink],[T[2],green],[L[2],blue],[H[3],red]])
    s+=dot(map(p),big?9:6,c,'white',2.1);
  return s;
}
{
  const base='direct-annulus/evidence/';
  const file='k40.manifest.json';
  const bytes=read(base+file);
  assert(read(base+'SHA256SUMS').toString().split('\n').includes(digest(bytes)+'  '+file));
  const {pieces}=JSON.parse(bytes);
  assert.equal(pieces.length,64);
  const xy=i=>pieces[i].record.farthest;
  const widths=pieces.map(({record,index},i)=>{
    assert.equal(i,index);
    assert(record.x_begin<=xy(i)[0]&&xy(i)[0]<record.x_end);
    const [x,y]=xy(i);
    // Use the exact coordinates. The JSON norm is too large for a JS integer.
    return Math.sqrt(Number(BigInt(x)**2n+BigInt(y)**2n))+Math.sqrt(40)-855000001;
  });
  assert.equal(widths.indexOf(Math.max(...widths)),10);
  assert.deepEqual(xy(10),J);
  assert.deepEqual(xy(63),[599595644,609775515]);
  const x=i=>72+6.28*i, y=r=>352-r*.00127;
  let s=text(9,29,'How far did each piece get?',24,ink,'start',700);
  s+=line([506,6],[506,458],pale);
  for(const r of [0,50000,100000,150000,200000]){
    const h=y(r);
    s+=line([63,h],[475,h],pale,1.5)+text(57,h+6,r?r/1000+'k':0,18,gray,'end');
  }
  for(let i=0;i<64;i++){
    const c=i===10?green:i===63?blue:'#99aeb9';
    s+=box(x(i)-2.05,y(widths[i]),4.1,y(0)-y(widths[i]),c);
    if(i===10||i===63){
      s+=dot([x(i),y(widths[i])],5.5,c,'white',1.2);
      s+=text(x(i),y(widths[i])-16,i===10?'J':'T',23,c,'middle',700);
    }
  }
  for(const i of [0,10,32,49,63])s+=mid(x(i),375,i,18,i===10?green:i===63?blue:gray,600);
  s+=mid(255,407,'Piece number, starting at the axis',19,ink,600);
  s+=mid(253,443,'Width through T  '+label(widths[63].toFixed(3)),19,blue,650);
  s+=text(531,29,'Go back three jumps from J',24,ink,'start',700);
  const map=([a,b])=>[631+a*15.5,92-b*15.5];
  // Inner edge of the finishing collar for width 208012.
  const edge=a=>Math.sqrt((855208013-Math.sqrt(40))**2-(J[0]+a)**2)-J[1];
  const arc=Array.from({length:61},(_,i)=>{let a=i/2-6;return map([a,edge(a)]);});
  s+=path('M538 48 H1003 V'+arc.at(-1)[1]+' L'+[...arc].reverse().join(' L')+' Z','none',0,'','#e3f3ec');
  s+=path('M'+arc.join(' L'),green,1.7,'5 4');
  s+=mid(818,74,'Can finish at 208,012',19,green,600);
  s+=branch(map,true);
  for(const [p,n,c] of [[T[2],'J',green],[L[2],'L',blue],[H[3],'H',red]]){
    const [u,v]=map(p);
    s+=mid(u+(n==='H'?23:-19),v+(n==='H'?15:-14),n,23,c,700);
    assert.equal(width(p)>=208012,n!=='H');
  }
  s+=text(533,347,'Same first 184,309 jumps',20,ink,'start',600);
  s+=line([654,325],[659,318],ink,2.2);
  s+=text(533,380,'Last possible width',18,gray);
  for(const [i,seq,n,c] of [[0,T,'J',green],[1,L,'L',blue],[2,H,'H',red]]){
    const at=597+158*i;
    s+=mid(at,411,n,21,c,700)+mid(at,443,label(width(seq.at(-1)).toFixed(3)),20,c,700);
  }
  write('ends.svg',1008,470,'Two pieces of the octant and three possible finishes',
    'Each bar represents the maximum width from a local search. Piece 10 reaches J. At width 208012 the outer collar contains J and L but misses H.',s);
}

{
  // Find the full component in the plane and count its shortest routes.
  const pts=[W],sites=new Set(),seen=new Set([key(W)]),depth=[0],count=[1];
  for(const [i,p] of pts.entries()){
    for(let a=-6;a<=6;a++)for(let b=-6;b<=6;b++){
      if(a*a+b*b>40)continue;
      const q=[p[0]+a,p[1]+b];
      if(sites.has(key(q)))continue;
      sites.add(key(q));
      if(prime(q)&&!seen.has(key(q))){
        pts.push(q);seen.add(key(q));
        depth.push(depth[i]+1);
      }
    }
  }
  const edges=[];
  for(let i=1;i<pts.length;i++){
    let routes=0;
    for(let j=0;j<i;j++)if(sq(pts[i],pts[j])<=40){
      if(depth[i]===depth[j]+1)routes+=count[j];
      edges.push([pts[i],pts[j]]);
    }
    count.push(routes);
  }
  assert.deepEqual([pts.length,sites.size,edges.length],[24,981,49]);
  const ci=pts.findIndex(p=>key(p)===key(C));
  assert.deepEqual([depth[ci],count[ci]],[8,4]);
  const via=[C,[-36,-20],[-31,-17],[-26,-14],[-25,-9],[-23,-5],[-19,-1],[-14,-2],W];
  for(const [i,p] of via.entries())assert(seen.has(key(p))&&(!i||sq(p,via[i-1])<=40));
  for(const p of pts)assert(norm(C)<=norm(p)&&norm(p)<=norm(W));
  assert.deepEqual([Math.floor(width(C)),Math.floor(width(W))],[207982,208011]);
  assert(!seen.has('0,0'));
  const map=([x,y])=>[464+9.35*x,89-9.35*y];
  let s=text(6,28,'Eight units to the left of J',24,ink,'start',700);
  for(const [a,b] of edges)s+=line(map(a),map(b),'#a1b0bc',2.1);
  for(let i=1;i<via.length;i++)s+=line(map(via[i-1]),map(via[i]),blue,4.5);
  for(const p of pts)s+=dot(map(p),6.4,via.some(q=>key(p)===key(q))?blue:gray,'white',1.4);
  s+=branch(map,false);
  for(const [p,n,c] of [[W,'W',blue],[[0,0],'J',green],[C,'C',blue]]){
    const [u,v]=map(p); s+=dot([u,v],8,c,'white',1.7)+mid(u,v+(n==='C'?30:-17),n,22,c,700);
  }
  s+=line(map([-7.1,0]),map([-.9,0]),ink,1.7,'3 5');
  s+=mid(427,74,'8',18,ink);
  s+=text(419,291,'24 primes',22,blue,'middle',700);
  s+=text(419,319,'49 jumps available',19,ink,'middle');
  s+=line([330,287],[256,258],gray,1.5);
  s+=line([17,396],[110.5,396],gray,2.4)+line([17,389],[17,403],gray,2)+line([110.5,389],[110.5,403],gray,2);
  s+=text(125,403,'10 units',18,gray);
  s+=line([688,5],[688,416],pale);
  s+=text(709,28,'Can we start at C?',23,ink,'start',700);
  s+=text(710,70,'Move the inner circle',20);
  s+=text(710,98,'one unit towards C.',20);
  const dist=Math.sqrt(Number(norm(C)));
  for(const [i,r] of [855207971,855207972].entries()){
    const yes=i===1, c=yes?green:red, y=144+119*i, x=710, d=dist-r;
    assert.equal(d<=Math.sqrt(40),yes);
    s+=text(x,y,label(r),20,ink,'start',600);
    s+=box(x,y+17,32*Math.sqrt(40),22,'#ddf1e9');
    s+=line([x,y+28],[x+32*d,y+28],c,3)+dot([x+32*d,y+28],6.5,c);
    s+=text(x,y+65,d.toFixed(3)+' to C',19,c,'start',600);
    s+=text(993,y+65,(yes?'In by ':'Miss by ')+Math.abs(d-Math.sqrt(40)).toFixed(3),19,c,'end',700);
  }
  s+=text(710,381,'The green strip is one',19,gray);
  s+=text(710,407,'jump wide, about 6.325.',19,gray);
  write('neighbour.svg',1008,425,'One of the closest wrong answers',
    'The 24 primes around W make up a separate component. Eight jumps, here in blue, take us from C to W. Moving the inner circle from 855207971 to 855207972 brings C into the inner collar.',s);
}
