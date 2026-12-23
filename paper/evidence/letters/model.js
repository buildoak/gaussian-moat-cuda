'use strict';
// A complete small TileOp calculation. The only data shared between the two
// halves below are the tile addresses and one 256-byte letter per tile.
const side = 5, margin = 2;
const faceNames = ['Bottom','Top','Left','Right'];
const delta = [[0,-1],[0,1],[-1,0],[1,0]];
const address = (i,j) => i+','+j;
const norm = (x,y) => x*x + y*y;
const earlierRow = (p,q) => p.y-q.y || p.x-q.x;
function ordinary(n) {
  if (n < 2) return false;
  for (let d=2; d*d<=n; d++) if (n%d===0) return false;
  return true;
}
function gaussian(x,y) {
  return x===0 ? y%4===3 && ordinary(y) : ordinary(norm(x,y));
}
function eligible(x,y,r,R) {
  return x>=0 && x<=y && norm(x,y)>=r*r && norm(x,y)<=R*R;
}
function active(i,j,r,R) {
  for(let y=side*j; y<=side*(j+1); y++)
    for(let x=side*i; x<=side*(i+1); x++)
      if(eligible(x,y,r,R)) return true;
  return false;
}
function linked(p,q) {
  return p!==q && norm(p.x-q.x,p.y-q.y)<=4;
}
// First member in the supplied order names each component.
function components(points) {
  const unseen=new Set(points), parts=[];
  for (const start of points) if (unseen.delete(start)) {
    const block=[start];
    for (const p of block) for (const q of unseen)
      if (linked(p,q)) { block.push(q); unseen.delete(q); }
    parts.push(block);
  }
  return parts;
}
function fence(tile,f) {
  return {along:f<2?'x':'y', across:f<2?'y':'x',
          at:side*((f<2?tile.j:tile.i)+(f%2))};
}
function survey(i,j,r,R,pin=null) {
  const points=[];
  // The end coordinates of the squares and margins are included.
  for(let y=side*j-margin; y<=side*(j+1)+margin; y++) {
    for(let x=side*i-margin; x<=side*(i+1)+margin; x++){
      if (!eligible(x,y,r,R) || !gaussian(x,y)) continue;
      // A pin forbids one landing on the second board in §7.4.
      if (pin && x===pin[0] && y===pin[1]) continue;
      const mark = norm(x,y)<=(r+2)**2 ? 1 : norm(x,y)>=(R-2)**2 ? 2 : 0;
      points.push({x,y,mark});
    }
  }
  // Five units on a side and a margin of two make every integer
  // position a member of a strip. There are no hidden groups here.
  const groups=components(points);
  const letter=new Uint8Array(256);
  if (groups.length>128) throw new Error('too many labels');
  for (const [g,block] of groups.entries()) for (const p of block) {
    p.label=g+1;
    if (p.mark) letter[(p.mark===1?196:212)+(g>>3)] |= 1<<(g%8);
  }
  if (!points.length) letter[228]=2;
  let slot=4;
  const faces=faceNames.map((name,f)=>{
    const {along,across,at}=fence({i,j},f);
    const strip=points.filter(p=>Math.abs(p[across]-at)<=margin)
      .sort((p,q)=>p[along]-q[along] || p[across]-q[across]);
    const ports=components(strip);
    if (slot+ports.length>196) throw new Error('too many ports');
    letter[f]=ports.length;
    for(const port of ports) letter[slot++]=port[0].label;
    return ports;
  });
  return {i,j,points,groups,faces,letter};
}
function farms(r,R,pin=null) {
  if (!Number.isInteger(r) || r<35 || r>46 || !(R===r+12 || (r===35&&R===48)))
    throw new RangeError('choose one of the thirteen small rings');
  const tiles=[];
  for (let i=0; i*side<=R; i++) for (let j=0; j*side<=R; j++)
    if (active(i,j,r,R)) tiles.push(survey(i,j,r,R,pin));
  return tiles;
}

// The reader starts here. No point, norm or distance routines below.
function decode(letter) {
  if (!(letter instanceof Uint8Array) || letter.length!==256 ||
      ![0,2].includes(letter[228])) throw new Error('invalid status or size');
  let slot=4;
  const lists=faceNames.map((_,f)=>{
    const count=letter[f];
    if (slot+count>196) throw new Error('too many ports');
    const labels=Array.from(letter.slice(slot,slot+count));
    if(labels.some(v=>v<1 || v>128)) throw new Error('bad label');
    slot+=count;
    return labels;
  });
  const mark=g=>{
    const byte=(g-1)>>3, bit=1<<((g-1)%8);
    return (letter[196+byte]&bit?1:0) + (letter[212+byte]&bit?2:0);
  };
  return {lists,mark};
}
function mail(tiles) {
  return tiles.map(({i,j,letter})=>({i,j,letter:letter.slice()}));
}
function openColumn(old, batch) {
  // Each live entry points to a class. Make one node per class, not
  // one per reference to it. A class carries two bits.
  const i=old.i+1, nodes=[];
  function make(mark) {
    const n={mark}; n.parent=n; nodes.push(n);
    return n;
  }
  function root(n) {
    while(n.parent!==n) n=n.parent;
    return n;
  }
  function join(x,y) {
    const a=root(x), b=root(y);
    if (a!==b) { a.parent=b; b.mark|=a.mark; }
  }
  function seam(first,second) {
    if (first.length!==second.length) throw new Error('unmatched lists');
    first.forEach((p,k)=>join(p,second[k]));
  }
  const past=old.marks.map(make);
  const rows=new Map();
  for(const entry of batch){
    const {j}=entry;
    if (entry.i!==i || rows.has(j)) throw new Error('bad tile address');
    const {lists,mark}=decode(entry.letter);
    const labels=new Map();
    const node=g=>{
      if (!labels.has(g)) labels.set(g,make(mark(g)));
      return labels.get(g);
    };
    const faces=lists.map(list=>list.map(node));
    rows.set(j,{faces,labels});
  }
  for (const [j,{faces}] of rows){
    if(rows.has(j-1)) seam(rows.get(j-1).faces[1],faces[0]);
    if(old.right.has(j)) seam(old.right.get(j).map(k=>past[k-1]),faces[2]);
  }
  const connected=nodes.some(n=>root(n).mark===3);
  const ids=new Map(), right=new Map(), marks=[];
  for (const j of [...rows.keys()].sort((a,b)=>a-b)){
    right.set(j,rows.get(j).faces[3].map(n=>{
      const key=root(n);
      if (!ids.has(key)) {
        marks.push(key.mark); ids.set(key,marks.length);
      }
      return ids.get(key);
    }));
  }
  // No local label, point, closed class or pointer survives.
  return {i,right,marks,yes:old.yes||connected};
}
function sweep(inbox) {
  const columns=[];
  for (const entry of inbox) (columns[entry.i]??=[]).push(entry);
  const states=[{i:-1,right:new Map(),marks:[],yes:false}];
  for (const batch of columns) states.push(openColumn(states.at(-1),batch));
  return states;
}
// Which subfamilies of the 28 letters already establish a crossing?
// Only join matching ports on common sides. A missing letter says nothing.
const quadrant=new Map([['3,7','A'],['3,6','B'],['2,7','C'],['2,6','D']]);
function lettersOnly(run,chosen,alsoOthers) {
  const subset=mail(run.tiles).filter(({i,j})=>{
    const name=quadrant.get(i+','+j);
    return name ? chosen.includes(name) : alsoOthers;
  });
  let s={i:-1,right:new Map(),marks:[],yes:false};
  for(let i=0;i<=6;i++) s=openColumn(s,subset.filter(t=>t.i===i));
  return {found:s.yes,count:subset.length};
}
