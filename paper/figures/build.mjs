// Run with Node to rebuild the five §1 diagrams. §2 imports only the drawing primitives.
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
import assert from 'node:assert/strict';

export const ink='#172F40', green='#08776B', gray='#627684', blue='#285C9D', red='#BC5029';
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;');
export const text=(x,y,s,size=20,c=ink,anchor='start',weight=400)=>
  `<text x="${x}" y="${y}" fill="${c}" font-size="${size}" font-weight="${weight}" text-anchor="${anchor}">${esc(s)}</text>`;
export const mid=(x,y,s,size=20,c=ink,weight=400)=>text(x,y,s,size,c,'middle',weight);
export const dot=([x,y],r,c,stroke='none',w=1.5)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${c}" stroke="${stroke}" stroke-width="${w}"/>`;
export const path=(d,c,w=2,dash='',fill='none')=>
  `<path d="${d}" stroke="${c}" stroke-width="${w}" ${dash?'stroke-dasharray="'+dash+'"':''} fill="${fill}"/>`;
export const line=(a,b,...args)=>path('M '+a+' L '+b,...args);
export const box=(x,y,w,h,c)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${c}"/>`;
export const sector=(x,y,r,c)=>path(`M ${x} ${y} V ${y-r} A ${r} ${r} 0 0 1 ${x+r/Math.SQRT2} ${y-r/Math.SQRT2} Z`,'none',0,'',c);
export function write(file,w,h,title,desc,body){
  assert(!/undefined|NaN|Infinity/.test(body));
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-labelledby="title desc">
<title id="title">${esc(title)}</title><desc id="desc">${esc(desc)}</desc>
${box(0,0,w,h,'white')}
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linecap="round" stroke-linejoin="round">
${body.replaceAll('><','>\n<')}
</g></svg>\n`;
  fs.writeFileSync(new URL(file,import.meta.url),svg);
}
if (process.argv[1] && fs.realpathSync(process.argv[1])===fileURLToPath(import.meta.url)) {
const prime=n=>{ if(n<2)return false;for(let d=2;d*d<=n;d++)if(n%d===0)return false;return true; };
const gp=(a,b)=>a&&b?prime(a*a+b*b):prime(Math.abs(a||b))&&Math.abs(a||b)%4===3;

// A common square grid. x,y give the bottom left of the actual displayed window.
function grid(x,y,d,left,right,bottom,top,step){
  const xy=([a,b])=>[x+(a-left)*d,y-(b-bottom)*d];
  let s='';
  for(let a=left;a<=right;a++){
    const [u,v]=xy([a,bottom]);
    s+=line([u,v],xy([a,top]),a===left?gray:'#D8E1E6',a===left?2:1);
    if((a-left)%step===0)s+=mid(u,v+32,a,19);
  }
  for(let b=bottom;b<=top;b++){
    const [u,v]=xy([left,b]);
    s+=line([u,v],xy([right,b]),b===bottom?gray:'#D8E1E6',b===bottom?2:1);
    if((b-bottom)%step===0&&b)s+=text(x-17,v+7,b,19,ink,'end');
  }
  s+=mid(x,xy([left,top])[1]-20,'b',21,ink,700)+mid(xy([right,bottom])[0]+27,y+6,'a',21,ink,700);
  return [s,xy];
}

{
  let [s,xy]=grid(37,307,52,0,5,0,5,1);
  const primes=[];
  for(let a=0;a<=5;a++)for(let b=0;b<=5;b++){
    if(gp(a,b))primes.push([a,b]);
    s+=gp(a,b)?dot(xy([a,b]),7,ink):dot(xy([a,b]),3,'#91A3AE');
  }
  assert.equal(primes.length,13);
  assert(gp(2,1)&&gp(3,0)&&!gp(5,0)&&!gp(0,0));
  s+=dot(xy([0,0]),7,'white',ink,2.5);
  s+=path('M141 255 l26 -26 H315 L343 69 H352',green,2);
  s+=dot(xy([2,1]),10,green,'white',2)+dot(xy([2,1]),13,'none',green,2);
  s+=text(362,71,'2 + i',29,green,'start',700)+text(362,109,'a = 2,   b = 1',21);
  s+=text(362,153,'2² + 1² = 5',23,ink,'start',700)+text(362,189,'5 is prime in ℤ.',20);
  s+=dot([372,250],7,ink)+text(394,257,'Gaussian prime');
  s+=dot([372,291],3,'#91A3AE')+text(394,298,'Other lattice point');
  write('01-prime-plane.svg',650,351,'Gaussian primes on a square lattice',
    'The first-quadrant square from 0 to 5. The point (2,1) has prime norm 5. The hollow origin is not prime.',s);
  console.log('First quadrant',primes.length,'Gaussian primes.');
}

{
  const cx=175,cy=173,d=31,r=157;
  let s=sector(cx,cy,r,'#CFEDE5');
  const xy=([a,b])=>[cx+a*d,cy-b*d];
  for(let i=0;i<8;i++){
    const t=i*Math.PI/4;
    s+=line([cx,cy],[cx+r*Math.cos(t),cy-r*Math.sin(t)],i%2?'#96A9B5':gray,1.6,i%2?'5 5':'');
  }
  s+=path('M175 16 A157 157 0 0 1 286.016 61.984',green,3);
  s+=text(cx-13,26,'Im',19,ink,'end')+text(312,201,'Re',19);
  s+=dot([cx,cy],6,'white',ink,2);
  let count=0,reflections=0;
  for(let a=-5;a<=5;a++)for(let b=-5;b<=5;b++){
    if(a*a+b*b>25||!gp(a,b))continue;
    count++;
    const highlight=Math.abs(a*b)===2;
    if(highlight)reflections++;
    s+=highlight?dot(xy([a,b]),9,green,'white',2)+dot(xy([a,b]),11,'none',green,1.7):dot(xy([a,b]),5.5,gray);
  }
  assert.equal(count,32);
  assert.equal(reflections,8);
  s+=path('M216 101 L227 56 H351',green,1.8);
  s+=text(365,64,'(1, 2)',24,green,'start',700)+text(365,101,'One of eight reflections',20);
  s+=text(365,192,'Canonical octant',23,ink,'start',700);
  s+=text(365,233,'0 ≤ a ≤ b',23,green,'start',700);
  s+=text(365,274,'45° clockwise from the')+text(365,301,'positive imaginary axis');
  write('05-symmetry.svg',650,347,'Eight reflections of a Gaussian prime',
    'The shaded sector runs clockwise from the positive imaginary axis to the diagonal. Reflections take (1,2) to all sign choices of (1,2) and (2,1).',s);
  console.log(count,'Gaussian primes within radius 5, including all eight images of (1,2).');
}

{
  const p=[10,19],q=[16,19],r=[10,27],K=36,d=25;
  const squared=(a,b)=>(a[0]-b[0])**2+(a[1]-b[1])**2;
  assert([p,q,r].every(v=>gp(...v))&&squared(p,q)===K&&squared(p,r)===64);
  let [s,xy]=grid(55,495,d,2,18,11,29,2);
  s+=`<circle cx="255" cy="295" r="${d*Math.sqrt(K)}" fill="${green}" fill-opacity=".065" stroke="${green}" stroke-width="2"/>`;
  s+=line(xy(p),xy(q),green,4)+line(xy(p),xy(r),red,3,'8 6');
  let count=0,neighbours=0;
  for(let a=2;a<=18;a++)for(let b=11;b<=29;b++)if(gp(a,b)){
    const near=squared([a,b],p)<=K;
    count++;
    if(near&&squared([a,b],p)>0)neighbours++;
    s+=near?dot(xy([a,b]),6,green,'white',1):dot(xy([a,b]),4,'white',gray,2);
  }
  for(const [v,label,c,dx,dy] of [[p,'p',ink,-17,24],[q,'q',green,19,-11],[r,'r',red,16,-10]]){
    const [x,y]=xy(v);
    s+=dot([x,y],9,c,'white',2)+mid(x+dx,y+dy,label,22,c,700);
  }
  s+=text(534,82,'Jump limit 6',26,ink,'start',700)+text(534,116,'K = 36',22);
  assert.equal(count,61);
  assert.equal(neighbours,23);
  s+=dot([542,177],8,ink)+text(565,184,'p = (10, 19)',22);
  s+=line([534,245],[578,245],green,4)+text(594,252,'6 units',23,green,'start',700);
  s+=text(534,288,'q = (16, 19) is in reach',21);
  s+=line([534,350],[578,350],red,3,'8 6')+text(594,357,'8 units',23,red,'start',700);
  s+=text(534,393,'r = (10, 27) is too far',21);
  s+=text(534,471,neighbours+' primes within one jump',20,green);
  write('02-jumps.svg',850,539,'A permitted jump and an excessive jump',
    'The distance from p to q is exactly the radius of six units. The distance from p to r is eight units.',s);
  console.log('K36 squared distances 36 and 64.',count,'primes,',neighbours,'neighbours.');
}
// 3. Paired canonical octants, 0 <= a <= b. Both are schematic point sets,
// not Gaussian primes. Right depicts the hypothetical unbounded alternative.
{
  const trunk=[[0,0],[1,1],[1,2],[2,3],[2,4],[3,5],[3,6],[4,7],[4,8],[3,9],[4,10],[3,11],[4,12]];
  const branches=[[1,3],[1,4],[1,5],[1,6],[2,7],[1,8],[1,9],[0,10],[3,4],[4,5],[5,5],[6,6],[7,7],[8,8]];
  const inner=[...trunk,...branches];
  const bridge=[[4,13],[5,14],[5,15],[5,16],[6,17],[6,18],[6,19]];
  const continuation=[[7,20],[7,21],[7,22]];
  const outer=[];
  for(let b=0;b<=20;b++) for(let a=0;a<=b;a++) {
    const r=Math.hypot(a,b);
    if(r>=16.5&&r<=20&&(17*a+11*b)%7<=2) outer.push([a,b]);
  }
  const key=([a,b])=>a+','+b, squared=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
  const dedup=vs=>[...new Map(vs.map(v=>[key(v),v])).values()];
  const route=[...trunk,...bridge,...continuation];
  if(route.some(([a,b])=>a<0||a>b)) throw Error('Route outside canonical octant');
  if(route.slice(1).some((v,i)=>squared(route[i],v)>2)) throw Error('Schematic route exceeds jump limit');
  // Repeating increments (1,1), (0,1), (0,1) extends the toy route without
  // bound and without increasing its step limit. This is NOT a prime path.
  let s='';
  for(const [shift,escaping] of [[0,false],[450,true]]){
    const x0=70+shift,y0=415,scale=16,r=20*scale,q=r/Math.SQRT2;
    const xy=([a,b])=>[x0+scale*a,y0-scale*b];
    const nodes=dedup([...inner,...outer,...(escaping?bridge:[])]);
    const reached=new Set(['0,0']), queue=[[0,0]];
    for(let i=0;i<queue.length;i++) for(const v of nodes) {
      if(!reached.has(key(v))&&squared(queue[i],v)<=2) { reached.add(key(v));queue.push(v); }
    }
    if(nodes.some(([a,b])=>a<0||a>b||Math.hypot(a,b)>20)) throw Error('Point outside displayed octant');
    if(!escaping) {
      if(reached.size!==inner.length) throw Error('Schematic moat has a leak');
      const minGap=Math.min(...inner.flatMap(p=>outer.map(q=>squared(p,q))));
      if(minGap<=2) throw Error('Invalid schematic separation');
    } else if(bridge.some(v=>!reached.has(key(v)))) throw Error('Escape route is not connected');
    s+=mid(shift+218,29,escaping?'Hypothetical escape':'Finite reachable set',23,ink,700);
    s+=sector(x0,y0,r,'#F3F7F8');
    s+=path(`M ${x0} ${y0-r} A ${r} ${r} 0 0 1 ${x0+q} ${y0-q}`,'#B1BFC7',1.5,'4 5');
    s+=line([x0,y0],[x0,y0-r-14],gray,1.6)+line([x0,y0],[x0+q,y0-q],gray,1.6);
    s+=text(x0-13,y0-r-5,'Im',19,ink,'end');
    for(const [i,p] of nodes.entries())for(const v of nodes.slice(i+1)){
      if(squared(p,v)>2)continue;
      const active=reached.has(key(p));
      s+=line(xy(p),xy(v),active?green:'#A2AFB8',active?2.7:1.6);
    }
    for(const v of nodes)s+=reached.has(key(v))?dot(xy(v),4.5,green):dot(xy(v),3.7,'white',gray,1.8);
    for(const v of escaping?[[0,10],[8,8]]:[[0,10],[8,8],[4,12]])s+=dot(xy(v),8,'none',red,2.4);
    if(escaping){
      const tail=[bridge.at(-1),...continuation];
      for(const [i,v] of continuation.entries())s+=line(xy(tail[i]),xy(v),green,2.7,'4 4');
      for(const v of continuation.slice(0,-1))s+=dot(xy(v),4.5,green);
      const [x,y]=xy(continuation.at(-1));
      s+=path(`M ${x-5} ${y+9} l5 -9 5 9`,green,2.7)+text(x+14,y+8,'∞',28,green);
    }else{
      const h=14.5*scale;
      s+=path(`M ${x0} ${y0-h} A ${h} ${h} 0 0 1 ${x0+h/Math.SQRT2} ${y0-h/Math.SQRT2}`,red,3);
      s+=text(x0+172,y0-152,'Moat',20,red,'start',700);
    }
    s+=dot([x0,y0],6,'white',ink,2)+mid(x0,y0+30,'(0, 0)');
    s+=text(x0+134,y0-43,escaping?'One route extends':'No route crosses',20);
    s+=text(x0+134,y0-15,escaping?'without bound.':'the gap.',20);
  }
  write('03-infinity.svg',900,460,'Schematic comparison at a fixed jump limit',
    'Left, no route leaves the origin component. Right, an invented point set allows a bounded-step continuation despite two dead ends. Neither uses Gaussian-prime data.',s);
  console.log('Paired octants checked: 0 <= a <= b; common step bound; blocked left component; connected right route with a bounded-step toy continuation (not prime data).');
}

// 4. Exact K=2 component. Exhaustive generation covers its neighbour margin.
{
  const K=2, bound=16, vertices=[[0,0]];
  for(let a=-bound;a<=bound;a++) for(let b=-bound;b<=bound;b++) if(gp(a,b)) vertices.push([a,b]);
  const key=([a,b])=>`${a},${b}`, all=new Map(vertices.map(v=>[key(v),v]));
  const reached=new Set(['0,0']), queue=[[0,0]];
  for(let i=0;i<queue.length;i++) {
    const [a,b]=queue[i];
    for(let da=-1;da<=1;da++) for(let db=-1;db<=1;db++) {
      if(!da&&!db || da*da+db*db>K) continue;
      const v=[a+da,b+db];
      if(Math.abs(v[0])>bound||Math.abs(v[1])>bound) throw Error('Component reached unchecked boundary');
      if(all.has(key(v))&&!reached.has(key(v))) { reached.add(key(v));queue.push(v); }
    }
  }
  const out=vertices.filter(v=>!reached.has(key(v)));
  const separation=Math.min(...queue.flatMap(([a,b])=>out.map(([c,d])=>(a-c)**2+(b-d)**2)));
  if(separation<=K) throw Error('Invalid moat illustration');
  for(const [a,b] of vertices) {
    for(const [c,e] of [[a,b],[a,-b],[-a,b],[-a,-b],[b,a],[b,-a],[-b,a],[-b,-a]]) {
      if(!all.has(key([c,e])) || reached.has(key([a,b]))!==reached.has(key([c,e]))) throw Error('Broken eightfold symmetry');
    }
  }
  const gapP=[11,4],gapQ=[11,6];
  if(!reached.has(key(gapP))||reached.has(key(gapQ))||!all.has(key(gapQ))) throw Error('Invalid highlighted gap');
  const globalMargin=bound+1-Math.max(...queue.flatMap(v=>v.map(Math.abs)));
  if(globalMargin**2<=separation) throw Error('Outside-window primes could give a smaller gap');
  if(reached.size!==101||separation!==4) throw Error('K2 component regression');
  console.log(`K2 regression checked: ${reached.size-1} reachable primes; global squared separation ${separation}; all possible outgoing neighbours checked; reflection symmetry checked.`);
}
// General boundary-group test: select I/O, then show two possible outcomes
// across both bands AND their gap. Synthetic points, NOT Gaussian-prime data.
{
  const ri=16,ro=28,d=2,band=3,scale=10;
  const polar=(r,t)=>[r*Math.sin(t*Math.PI/180),r*Math.cos(t*Math.PI/180)];
  const radial=(start,end,angle)=>{
    const out=[];
    for(let r=start;r<=end+1e-9;r+=1.5) out.push(polar(r,angle+Math.sin(r*.6)));
    return out;
  };
  const sq=(p,q)=>(p[0]-q[0])**2+(p[1]-q[1])**2;
  const key=p=>p.map(v=>Math.abs(v)<1e-8?'0':v.toFixed(7)).join(',');
  const dedup=ps=>[...new Map(ps.map(p=>[key(p),p])).values()];
  const reflect=ps=>dedup(ps.flatMap(([a,b])=>[[a,b],[-a,b],[a,-b],[-a,-b],[b,a],[-b,a],[b,-a],[-b,-a]]));
  const flood=(ps,seeds)=>{
    const seen=new Set(seeds.map(key)),queue=[...seeds];
    for(let i=0;i<queue.length;i++) for(const p of ps) if(!seen.has(key(p))&&sq(queue[i],p)<=d*d+1e-8) {
      seen.add(key(p));queue.push(p);
    }
    return seen;
  };
  const inRing=p=>Math.hypot(...p)>=ri-1e-8&&Math.hypot(...p)<=ro+1e-8;
  const inI=p=>inRing(p)&&Math.hypot(...p)<=ri+band+1e-8;
  const inO=p=>inRing(p)&&Math.hypot(...p)>=ro-band-1e-8;
  if(band<d||ro-ri<=2*band) throw Error('Bands too thin or not separated');
  const nodes=dedup([
    ...radial(16.5,21,12),...radial(16.5,22.5,30),
    ...radial(24,27,12),...radial(25.5,27,30),
    polar(20,42),polar(21.5,42),polar(26,43),polar(27.5,43)
  ]);
  if(nodes.some(([a,b])=>a<0||a>b||!inRing([a,b]))) throw Error('Point outside tested octant annulus');
  // The crossing variant adds one gap point, leaving the selected I/O groups
  // unchanged. Each outcome is checked on the complete eightfold reflection.
  let s='';
  for(let j=0;j<3;j++) {
    const panelNodes=j===2?dedup([...nodes,polar(22.5,12+Math.sin(22.5*.6))]):nodes;
    if(panelNodes.some(p=>!inRing(p))) throw Error('Point outside annulus');
    const all=reflect(panelNodes),innerReach=flood(all,all.filter(inI)),outerReach=flood(all,all.filter(inO));
    const crosses=all.filter(inO).some(p=>innerReach.has(key(p)));
    assert.equal(crosses,all.filter(inI).some(p=>outerReach.has(key(p))));
    if(!all.some(inI)||!all.some(inO)||crosses!==(j===2)) throw Error('Wrong boundary-group test verdict');
    assert.deepEqual(panelNodes.filter(inI),nodes.filter(inI));
    assert.deepEqual(panelNodes.filter(inO),nodes.filter(inO));
    assert.equal(all.length,j===2?152:144);
    const x=70+280*j,y=367,xy=([a,b])=>[x+a*scale,y-b*scale];
    const arc=r=>`M ${x} ${y-r*scale} A ${r*scale} ${r*scale} 0 0 1 ${xy(polar(r,45))}`;
    s+=mid(x+80,58,['Both collars','No crossing','Crossing'][j],22,ink,700);
    s+=sector(x,y,ro*scale,'#D6E5F7')+sector(x,y,(ro-band)*scale,'#F4F6F7');
    s+=sector(x,y,(ri+band)*scale,'#CAEAE1')+sector(x,y,ri*scale,'white');
    for(const r of [ri,ri+band,ro-band,ro])s+=path(arc(r),r<22?green:blue,1.35);
    s+=path(`M ${x} ${y-ro*scale} V${y} L ${xy(polar(ro,45))}`,gray,1.5);
    for(const [lo,hi,label,c] of [[ri,ri+band,'I',green],[ro-band,ro,'O',blue],[ri+band,ro-band,'Gap',gray]]){
      const top=y-hi*scale,bottom=y-lo*scale;
      s+=path(`M${x-7} ${top} h-8 V${bottom} h8`,c,1.6);
      if(j===0||label!=='Gap')s+=text(x-22,(top+bottom)/2+7,label,20,c,'end',700);
    }
    s+=dot([x,y],6,'white',ink,2)+text(x+15,y+6,'Origin',19);
    if(!j)s+=text(x+76,y-33,'Unexplored',19,gray)+text(x+76,y-9,'interior',19,gray);
    const reached=p=>innerReach.has(key(p));
    if(j)for(const [i,p] of panelNodes.entries())for(const q of panelNodes.slice(i+1)){
      if(sq(p,q)>d*d+1e-8)continue;
      s+=line(xy(p),xy(q),reached(p)?green:gray,reached(p)?3.6:2.3,reached(p)?'':'4 4');
    }
    for(const p of panelNodes){
      if(!j&&!inI(p)&&!inO(p))continue;
      if(inO(p))s+=dot(xy(p),6.3,'white',blue,2.1);
      if(reached(p))s+=dot(xy(p),inO(p)?4.4:5.6,green);
      else if(!inO(p))s+=dot(xy(p),4.3,'white',gray,2);
    }
    if(j===2){
      assert(panelNodes.some(p=>inO(p)&&reached(p)));
      const [u,v]=xy(panelNodes.at(-1));
      s+=dot([u,v],9.5,'none',red,2);
      s+=dot([x+92,y-49],9.5,'none',red,2)+dot([x+92,y-49],5.6,green);
      s+=text(x+108,y-43,'Extra point',19,red,'start',700);
    }
    const lines=[['Each band has radial','width √K.'],['This annulus','establishes a moat.'],['A path from the origin','remains unverified.']][j];
    lines.forEach((t,i)=>{s+=mid(x+80,413+25*i,t,20);});
    console.log('Annulus',j+1,'reflected points',all.length,'crossing',crosses);
  }
  s+=mid(150,22,'SELECT',18,gray,700)+mid(570,22,'TWO POSSIBLE OUTCOMES',18,gray,700);
  s+=line([291,7],[291,444],'#CAD5DA',1.4);
  write('06-annular-test.svg',855,452,'Selecting collars and testing for a crossing',
    'In this schematic test the inner collar I lies below the outer collar O. A single intermediate point connects the collars on the right. The test leaves the interior unexplored.',s);
  console.log('Boundary-group schematics checked: band thickness ≥ jump limit; positive gap; all annular points included; both negative and positive crossing verdicts checked after eightfold reflection.');
  const R=80_000_000,count=R*R/(4*Math.log(R)),density=2/(Math.PI*Math.log(R));
  if(Math.round(count/1e12)!==88||Math.abs(density*100-3.50)>.01) throw Error('Incorrect count illustration');
  console.log(`Tsuchimura leading estimate checked: ${count} octant primes; ${density*100}% of octant lattice points at R=${R}. Not an exact count.`);
}
}
