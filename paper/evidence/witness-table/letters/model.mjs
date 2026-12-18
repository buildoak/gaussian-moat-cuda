// Square coordinates in this experiment lie in [-6,262] on each axis.
const id=([x,y])=>x+512*y;
const cmp=(p,q)=>id(p)-id(q);
const step=[];
for(let x=-6;x<=6;x++)for(let y=-6;y<=6;y++)
  if(x*x+y*y<=40&&(x||y))step.push(id([x,y]));

function partition(sites,order) {
  const sorted=[...sites].sort(order);
  const left=new Map(sorted.map(p=>[id(p),p]));
  const groups=[],owner=new Map(),edges=[];
  for(const p of sorted) {
    if(!left.has(id(p)))continue;
    const group=[p];
    groups.push(group);
    left.delete(id(p));
    for(const u of group) {
      owner.set(id(u),group);
      for(const d of step) {
        const v=left.get(id(u)+d);
        if(!v)continue;
        left.delete(id(v));
        group.push(v);
      }
    }
  }
  const set=new Map(sorted.map(p=>[id(p),p]));
  for(const p of sorted)for(const d of step)if(d>0){
    const q=set.get(id(p)+d);
    if(q)edges.push([p,q]);
  }
  return {groups,owner,edges};
}

export const faces=['bottom','top','left','right'];
function writeLetter(field,extra) {
  const {z,dots,side}=field;
  const sites=extra?[...dots,z]:dots;
  const {groups,owner,edges}=partition(sites,cmp);
  const counts=[],slots=[],required=new Set();
  // We order the components on each strip by the first point encountered
  // along the side. Break ties in the direction across the strip.
  for(const [f,axis] of [1,1,0,0].entries()) {
    const wall=f%2?side:0;
    const points=sites.filter(p=>Math.abs(p[axis]-wall)<=6);
    const ports=partition(points,(a,b)=>a[1-axis]-b[1-axis]||a[axis]-b[axis]).groups;
    counts.push(ports.length);
    ports.forEach((pts,i)=>{
      const group=owner.get(id(pts[0]));
      slots.push({face:faces[f],position:i+1,pts,group});
      required.add(group);
    });
  }
  const labels=new Map(groups.filter(g=>required.has(g)).map((g,i)=>[g,i+1]));
  const bytes=new Uint8Array(256);
  bytes.set(counts);
  bytes.set(slots.map(s=>labels.get(s.group)),4);
  return {sites,owner,edges,slots,bytes,
    stats:[sites.length,edges.length,groups.length,labels.size]};
}

export function compute(field) {
  const letters=[writeLetter(field,false),writeLetter(field,true)];
  const [x,y]=field.z;
  const twin=field.z[0]+field.corner[0]===280907479;
  const a=twin?[x-2,y-4]:[x-1,y+5], b=twin?[x-2,y+6]:[x+5,y-1];
  const g=letters[0].owner;
  const first=g.get(id(a)),second=g.get(id(b));
  const colours=new Map();
  for(const p of first)colours.set(id(p),0);
  for(const p of second)colours.set(id(p),1);
  const changed=[];
  letters[0].bytes.forEach((n,i)=>{if(letters[1].bytes[i]!==n)changed.push(i)});
  return {field,letters,twin,a,b,first,second,colours,changed};
}

export function address(m,i) {
  const s=m.letters[0].slots[i-4];
  if(!s) {
    if(i<4)return 'Number of ports at the '+faces[i];
    if(i<196)return 'Unused port slot';
    if(i<212)return 'Inner collar mask';
    if(i<228)return 'Outer collar mask';
    return i===228?'Status byte':'Reserved byte';
  }
  return s.face[0].toUpperCase()+s.face.slice(1)+' port '+s.position;
}

const paper='#173744', green='#087469', blue='#285d9d', red='#bc4a28';
function path(d,stroke,width,other='') {
  return d?`<path d="${d}" fill="none" stroke="${stroke}" stroke-width="${width}" ${other}/>`:'';
}
function spots(points,c,r,to) {
  return path(points.map(p=>'M'+to(p)+'h.01').join(''),c,2*r,'stroke-linecap="round"');
}

export function graph(m,add,zoom=false,selected=-1) {
  const {field:{z,side},letters,twin,colours,a,b}=m;
  const {slots,sites,edges}=letters[Number(add)];
  const size=440;
  const small=side===24;
  const scale=zoom?19:400/(side+12);
  const origin=zoom?z:[side/2,side/2];
  const xy=([u,v])=>[+(220+(u-origin[0])*scale).toFixed(2),+(220-(v-origin[1])*scale).toFixed(2)];
  const onScreen=p=>!zoom||Math.max(Math.abs(z[0]-p[0]),Math.abs(z[1]-p[1]))<=12;
  const segment=([p,q])=>onScreen(p)||onScreen(q)?'M'+xy(p)+'L'+xy(q):'';
  const rect=(lo,hi,colour,props='')=>{
    const [x,y]=xy(lo),[u,v]=xy(hi);
    return `<rect x="${x}" y="${v}" width="${+(u-x).toFixed(2)}" height="${+(y-v).toFixed(2)}" fill="${colour}" ${props}/>`;
  };
  let s=rect([-6,-6],[side+6,side+6],'#e2f1ef','stroke="#9ac5be"');
  s+=rect([6.5,6.5],[side-6.5,side-6.5],'white');
  const strip=small?1.3:1;
  s+=rect([0,0],[side,side],'none',`stroke="#3c897e" stroke-width="${strip}" stroke-dasharray="5 4"`);
  if(!zoom) {
    for(const [x,y,label,angle] of [[220,14,'Top',0],[220,437,'Bottom',0],
        [13,220,'Left',-90],[426,220,'Right',90]])
      s+=`<text x="${x}" y="${y}" font-size="15" text-anchor="middle" fill="${paper}" transform="rotate(${angle} ${x} ${y})">${label}</text>`;
  }
  const dark=zoom||small;
  const normal=edges.filter(([p,q])=>p!==z&&q!==z);
  s+=path(normal.filter(([p])=>!colours.has(id(p))).map(segment).join(''),'#bbcad1',dark?1.65:.75);
  s+=spots(sites.filter(p=>p!==z&&!colours.has(id(p))&&onScreen(p)),'#79909a',dark?3.7:1.04,xy);
  s+=path(normal.filter(([p])=>colours.has(id(p))).map(segment).join(''),blue,dark?2.1:1.25);
  if(add)s+=path(edges.filter(([p,q])=>p===z||q===z).map(segment).join(''),red,dark?3.5:2,
                 dark?'stroke-dasharray="6 4"':'');
  const focus=slots[selected-4];
  if(focus) {
    const points=focus.group.filter(onScreen);
    s+=spots(points,'#fff3cc',dark?6.7:2.45,xy);
    s+=spots(points,'#89570a',dark?4.7:1.75,xy);
    for(const p of focus.pts.filter(onScreen)){
      const [x,y]=xy(p);
      s+=`<circle cx="${x}" cy="${y}" r="${dark?10:4}" stroke="#704109" fill="none" stroke-width="1.7"/>`;
    }
  }
  for(const [points,c] of [[m.second,blue],[m.first,green]]) {
    const local=points.filter(onScreen);
    s+=spots(local,'white',dark?6:2,xy)+spots(local,c,dark?5:1.55,xy);
  }
  const [cx,cy]=xy(z);
  const r=dark?8:4;
  if(!dark) s+=`<circle cx="${cx}" cy="${cy}" r="16" fill="none" stroke="${red}" stroke-width="2"/>`;
  s+=`<path d="M${cx} ${cy-r}l${r} ${r} -${r} ${r} -${r} -${r}Z" fill="${add?red:'white'}" stroke="${red}" stroke-width="2"/>`;
  if(dark) {
    const label=(p,dx,dy,name,c)=>{
      const [x,y]=xy(p);
      return `<text x="${x+dx}" y="${y+dy}" fill="${c}" font-size="20" font-weight="bold" stroke="white" stroke-width="3" paint-order="stroke" text-anchor="middle">${name}</text>`;
    };
    s+=label(a,-17,6,twin?'A':'P',green);
    s+=label(b,twin?-17:17,6,twin?'C':'Q',blue);
    s+=label(z,twin?20:-19,6,twin?'Z′':'Z',red);
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${size} ${size}" role="img" aria-label="${twin?'A and the blue primes':'P and Q'} ${add?'joined by the extra dot':'in separate groups'}. ${zoom?'Close up.':'The shaded area contains the strips.'}" font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round">${s}</svg>`;
}

// For a proposed side this is just a question of remainders.
export function testSize(s) {
  const x=175926686n%s, y=836802521n%s;
  const place=(a,b)=>{
    const names=[];
    if(b<=6n)names.push('bottom');
    if(b+6n>=s)names.push('top');
    if(a<=6n)names.push('left');
    if(a+6n>=s)names.push('right');
    return names.length?names.join(' and '):'inside';
  };
  const p=place(x-1n,y+5n),q=place(x+5n,y-1n),z=place(x,y);
  return {x,y,p,q,z,ok:z==='inside'&&p!=='inside'&&q!=='inside'};
}
