// Figure 56. Run with Node from any directory in the release checkout.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import {createHash} from 'node:crypto';
import {gunzipSync} from 'node:zlib';
import {prime, norm, dist, T} from './last-jump-points.mjs';
import {ink, green, red, path, line, box, dot, mid, text, write} from './build.mjs';

const get = file => fs.readFileSync(new URL(file, import.meta.url));
const sha = bytes => createHash('sha256').update(bytes).digest('hex');
const evidence = '../evidence/release/measurements/';
const rows = JSON.parse(get(evidence+'records.json'))['probe-start'].rows;
const selected = rows.filter(r => r.id === 'cal36-w15787');
assert.equal(selected.length,1);
const [row] = selected;
const hash = row.original_sha256['span-cert.json'];
assert.equal(hash,'7eb6325923b75da11f741035675e2e62e7665e014e03aba7bd8ef1465bc16389');
const longBytes = gunzipSync(get(evidence+hash+'.path.gz'));
const shortBytes = get('../../verification/direct-walk/calibration.json');
assert.equal(sha(longBytes),hash);
assert.equal(sha(shortBytes),'08ecb2b990cc7c7408551443f626460a0b554343b8b79e385c44bd14605b8679');
const inner = 80000000, outer = 80015787, side = 256, margin = 6;
const tested = new Set();
function check(walk, n){
  assert.equal(walk.length,n);
  assert.equal(new Set(walk.map(String)).size,n);
  assert(norm(walk[0]) <= (inner+margin)**2);
  assert(norm(walk.at(-1)) >= (outer-margin)**2);
  assert.deepEqual(walk.at(-1),T);
  for (const [i, p] of walk.entries()) {
    const q=norm(p);
    assert(p.every(Number.isSafeInteger) && p[0]>0 && p[0]<=p[1]);
    assert(Number.isSafeInteger(q) && q >= inner**2 && q <= outer**2);
    if(!tested.has(q)){assert(prime(q)); tested.add(q);}
    if(i) assert(dist(p,walk[i-1])<=36);
  }
  return walk;
}
function read(bytes,n){
  const {r_inner,r_outer,k_sq,region,path} = JSON.parse(bytes);
  assert.deepEqual([r_inner,r_outer,k_sq,region],[inner,outer,36,'full-octant']);
  return check(path.map(({a,b})=>[a,b]),n);
}
const full=read(longBytes,10333), direct=read(shortBytes,9093);

// Traverse the reported chain. All its tiles are far above the octant diagonal.
// For these columns the smallest ordinate is at the right edge and the
// largest is at the left. A closed square includes a lower boundary multiple.
function floorRoot(n) {
  const a=Math.floor(Math.sqrt(n));
  return a*a>n ? a-1 : (a+1)**2<=n ? a+1 : a;
}
function tilesInChain() {
  const trace = row.spanning_trace.stitch_path;
  const edges = [...trace.inner_path_edges,trace.final_bridge,...trace.outer_path_edges.slice().reverse()];
  const vertex=(e,p='')=>[e[p+'tile_index'],e[p+'group_label']].join('/');
  const nodes=[vertex(trace.inner_source)];
  for(const e of edges){
    const a=vertex(e,'lhs_'), b=vertex(e,'rhs_');
    assert([a,b].includes(nodes.at(-1)) && e.lhs_ordinal===e.rhs_ordinal);
    nodes.push(nodes.at(-1)===a?b:a);
  }
  assert.equal(nodes.at(-1),vertex(trace.outer_source));
  assert.equal(nodes.length,190);
  assert.equal(new Set(nodes).size,190);
  const ids=new Set(nodes.map(x=>Number(x.split('/')[0])));
  assert.equal(ids.size,157);
  const out=[];
  for(let i=0, base=0; ids.size; i++){
    const l=i*side,r=l+side;
    assert(2*r*r<inner**2);
    const lo=Math.floor(floorRoot(inner**2-r*r-1)/side);
    const hi=Math.floor(floorRoot(outer**2-l*l)/side);
    for(let j=lo;j<=hi;j++) if(ids.delete(base++)) out.push([i,j]);
  }
  return out;
}
const tiles=tilesInChain();
// The sorted list agrees with the independent trace reader in stitch.py.
assert.equal(sha(JSON.stringify(tiles)),'f22af14c93b21cb519882dc64c40b259af80dba9316f072102d81d2163f68eb1');
const rect=([i,j])=>[i*side-margin,j*side-margin,(i+1)*side+margin,(j+1)*side+margin];
const halos=tiles.map(rect);
const inside=([x,y])=>halos.some(([a,b,c,d])=>a<=x && x<=c && b<=y && y<=d);
const outside=p=>!inside(p);
assert(full.every(inside));
assert.equal(direct.filter(outside).length,618);

// Consecutive common primes delimit comparable stretches. The initial stretch
// begins at two different primes. Count jumps, hence the index differences.
const position=new Map(full.map((p,i)=>[String(p),i]));
const shared=direct.flatMap((p,j)=>position.has(String(p))?[[position.get(String(p)),j]]:[]);
assert.equal(shared.length,7638);
assert(shared.every(([i],k)=>k===0 || i>shared[k-1][0]));
let suffix=0;
while(dist(full.at(-1-suffix),direct.at(-1-suffix))===0) suffix++;
assert.equal(suffix,221);
const changes=[];
for (const [k,[u,v]] of shared.entries()){
  const [i,j]=k?shared[k-1]:[0,0];
  const saved=(u-i)-(v-j);
  if(!saved) continue;
  const extra=direct.slice(j,v+1).filter(outside);
  changes.push({i,j,u,v,saved,extra});
}
assert.deepEqual(changes.map(({i,j,u,v,extra})=>[u-i,v-j,extra.length]),
  [[196,146,66],[280,153,68],[178,174,62],[1028,545,379],[753,177,43]]);
assert.equal(changes.reduce((sum,x)=>sum+x.saved,0),full.length-direct.length);
const {i,j,u,v,extra}=changes.at(-1);
const old=full.slice(i,u+1), shortcut=direct.slice(j,v+1);
assert.deepEqual(old[0],[6707576,79730841]);
assert.deepEqual(old.at(-1),[6707227,79731368]);
assert.deepEqual(old[0],shortcut[0]);
assert.deepEqual(old.at(-1),shortcut.at(-1));
assert.deepEqual(shortcut.slice(28,71),extra);
const extraTile=[26201,311449];
assert(!tiles.some(t=>String(t)===String(extraTile)));
assert(extra.every(p=>p.every((x,k)=>x>extraTile[k]*side && x<(extraTile[k]+1)*side)));
// Replace only X to Y. Both original endpoints and the whole rest of the walk survive.
const combined=check([...full.slice(0,i),...shortcut,...full.slice(u+1)],9757);
assert.deepEqual(combined[0],full[0]);
assert.deepEqual(combined.filter(outside),extra);
console.log('Checked 157 halos, 7,638 common sites, 221 final sites, 618 outside.');
console.log('Saved jumps',changes.map(e=>e.saved).join(' + '),'= 1240');
console.log('One extra tile',extraTile,'gives a walk in',combined.length-1,'jumps.');


// Equal scales along both axes within each window. Keep every jump, including
// ones much smaller than the overview's line width.
const round=x=>+x.toFixed(3);
const world=(a,b,x,y,d)=>Object.assign(([u,v])=>[round(x+(u-a)*d),round(y-(v-b)*d)],{d});
function route(points,xy,c,w) {
  const steps=points.slice(1).map(([a,b],k)=>[a-points[k][0],b-points[k][1]].join(' '));
  return `<g transform="translate(${xy(points[0])}) scale(${xy.d},${-xy.d})">`+
    path('M0 0l'+steps.join(' '),c,w/xy.d)+'</g>';
}
const frame=(x,y,w,h,c,sw=1,dash='')=>path(`M${x} ${y}h${w}v${h}h${-w}Z`,c,sw,dash);
const label=(x,y,s,c=ink)=>text(x,y,s,21,c,'start',700);
const fill='#D8E4EB',border='#8199A6',dim='#506676';
function survey(xy,x,y,w,h) {
  // In both close-ups all corners lie in the annulus and inside the octant.
  const rects=halos.flatMap(([a,b,c,d])=>{
    const [l,down]=xy([a,b]),[r,up]=xy([c,d]);
    if(l>x+w || r<x || up>y+h || down<y) return [];
    return [`M${l} ${up}H${r}V${down}H${l}Z`];
  }).join('');
  return path(rects,border,2,'',fill)+path(rects,'none',0,'',fill);
}
function ruler(x,y,d,n){
  const w=round(d*n);
  return path(`M${x} ${y-5}v10m0 -5h${w}m0 -5v10`,ink,2)+text(x+w+8,y+6,n.toLocaleString('en-US'),19,ink);
}
const inset=[6707442,79730925,6707557,79731105];
const closeup=[6706630,79730129,6707740,79731465];
const contains=([a,b,c,d],[x,y])=>a<=x && x<=c && b<=y && y<=d;
assert([...shortcut,...old].every(p=>contains(closeup,p)));
assert(extra.every(p=>contains(inset,p)));
assert(norm(closeup)>=inner**2 && norm(closeup.slice(2))<=outer**2);
assert(contains(closeup,inset) && contains(closeup,inset.slice(2)));
let svg='';
{
  const xy=world(6702865,79718621,18,466,.026);
  svg+=label(7,24,'Jumps saved');
  svg+=ruler(8,66,xy.d,2000);
  svg+=route(direct,xy,green,2.6)+route(full,xy,ink,2.5);
  for (const {saved,extra} of changes){
    const [x,y]=xy(extra[Math.floor(extra.length/2)]);
    const z=saved===576 ? red:ink;
    svg+=line([x+6,y],[164,y],dim,1.45);
    svg+=text(209,y+7,saved,21,z,'end',700);
    svg+=dot([x,y],5.5,'white',z,2.7);
  }
  const [x,y]=xy(T);
  svg+=dot([x,y],5,ink)+label(x+14,y+6,'T');
  svg+=mid(42,505,'Starts',19);
  svg+=line([8,520],[210,520],border,1.5);
  svg+=text(10,548,'Total',20,ink)+text(209,548,'1,240',21,ink,'end',700);
}
{
  const xy=world(...closeup.slice(0,2),242,473,.315);
  const [x,y]=xy(closeup), [r,u]=xy(closeup.slice(2));
  const w=round(r-x),h=round(y-u);
  svg+=label(x,24,'576 fewer jumps from X to Y');
  svg+=`<clipPath id="detail"><rect x="${x}" y="${u}" width="${w}" height="${h}"/></clipPath><g clip-path="url(#detail)">`;
  svg+=survey(xy,x,u,w,h);
  svg+=route(old,xy,ink,3.2)+route(shortcut,xy,green,3.7)+route(extra,xy,red,3.7);
  const [a,b]=xy(inset),[c,d]=xy(inset.slice(2));
  svg+=frame(a,d,round(c-a),round(b-d),red,2.1);
  svg+=ruler(x+16,u+26,xy.d,256);
  svg+=line([350,219],[380,219],dim,1.5)+label(390,226,'753');
  svg+=line([482,112],[523,112],dim,1.5)+label(533,119,'177',green);
  svg+='</g>'+frame(x,u,w,h,border,1.2);
  const [sx,sy]=xy(old[0]),[tx,ty]=xy(old.at(-1));
  svg+=dot([sx,sy],6.5,ink,'white',1.8)+label(sx+12,sy+4,'X');
  svg+=dot([tx,ty],6.5,ink,'white',1.8)+label(tx+10,ty-9,'Y');
  svg+=line([247,505],[294,505],ink,3.3)+text(306,512,'753 jumps in the 157 halos',20);
  svg+=line([247,539],[294,539],green,4)+text(306,546,'177 jumps with one more tile',20,green);
}
{
  const xy=world(...inset.slice(0,2),649,473,2.34);
  const [x,y]=xy(inset), [r,u]=xy(inset.slice(2));
  const w=round(r-x),h=round(y-u);
  svg+=label(x,24,'43 primes outside');
  svg+=`<clipPath id="corner"><rect x="${x}" y="${u}" width="${w}" height="${h}"/></clipPath><g clip-path="url(#corner)">`;
  svg+=survey(xy,x,u,w,h)+route(shortcut,xy,dim,1.25);
  for(const p of extra){
    const nearest=Math.min(...extra.filter(q=>q!==p).map(q=>Math.sqrt(dist(p,q))));
    svg+=dot(xy(p),round(Math.min(3.4,nearest*xy.d*.41)),red);
  }
  const [a,b]=xy(extra[0]),[c,d]=xy(extra.at(-1));
  svg+=line([a-8,b],[763,b],dim,1.4)+label(720,b+7,'1st');
  svg+=line([c+2,d+9],[c+24,d+65],dim,1.4)+label(c+10,d+88,'43rd');
  svg+=ruler(786,u+40,xy.d,20);
  svg+='</g>'+frame(x,u,w,h,red,2.1);
  svg+=box(649,495,28,17,fill)+text(691,512,'157 halos',20);
  svg+=dot([663,539],4.4,red)+text(691,546,'Prime outside',20,red);
}
write('two-routes.svg',940,560,'A shortcut through one more tile',
  'Read upwards from the two starts. Five stretches save 50, 127, 4, 483 and 576 jumps on the way to T. The last of these runs from X to Y. The route of 753 jumps stays in the shaded union of 157 halos. A route of 177 jumps uses 43 primes outside it, all in one more tile. The right panel enlarges the boxed corner.',svg);
