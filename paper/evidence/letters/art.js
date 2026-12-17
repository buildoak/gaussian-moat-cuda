'use strict';
const ink='#132f39', dark='#0d5151', teal='#006958', blue='#225ba1', rust='#ae3716',
      pale='#dde5e4', shade='#546c74', paper='#ffffff', hot='#fbe5d9';
const portInk=['#643685','#086858','#985916'];
const svgText=(x,y,t,size=20,color=ink,weight=460,pos='start',font='Arial, Helvetica, sans-serif')=>
  `<text x="${x}" y="${y}" font-family="${font}" font-weight="${weight}" font-size="${size}" fill="${color}" text-anchor="${pos}">${t}</text>`;
const mid=(x,y,t,size,color,weight)=>svgText(x,y,t,size,color,weight,'middle');
const box=(x,y,w,h,fill,stroke='none',th=1,r=0)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${th}"/>`;
const seg=(x,y,u,v,color=ink,th=2,dash='')=>`<line x1="${x}" y1="${y}" x2="${u}" y2="${v}" stroke="${color}" stroke-width="${th}" stroke-linecap="round"${dash?' stroke-dasharray="'+dash+'"':''}/>`;
const dot=(x,y,r,fill,stroke=paper,th=2)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${th}"/>`;
function panel(width,height,label,content) {
  return `<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="${label}" width="${width}" height="${height}" viewBox="0 0 ${width} ${height}"><title>${label}</title>${box(0,0,width,height,paper)}${content}</svg>`;
}
function selectedPair(tiles) {
  return [2,3].map(i=>tiles.find(t=>t.i===i&&t.j===7));
}
function pairMap(tiles,stage=1,focus=0) {
  const [a,b]=selectedPair(tiles);
  const map=new Map([...a.points,...b.points].map(p=>[address(p.x,p.y),p]));
  const step=38, X=x=>54+(x-8)*step, Y=y=>79+(42-y)*step;
  const id=new Map();
  a.faces[3].forEach((pts,k)=>pts.forEach(p=>id.set(address(p.x,p.y),k+1)));
  const anchor=a.faces[3].map(pts=>address(pts[0].x,pts[0].y));
  let s=box(X(8)-17,Y(42)-17,14*step+34,9*step+34,'#f7f9f9');
  s+=box(X(13)-17,Y(42)-17,4*step+34,9*step+34,'#e0efec');
  const label=(x,y,t,sz=20,c=shade,bold=500)=>mid(X(x),y,t,sz,c,bold);
  s+=label(10,28,'Left square',21,ink,650)+label(15,28,'Common strip',21,dark,650)+label(20,28,'Right square',21,ink,650);
  s+=seg(X(13)-17,44,X(17)+17,44,dark,2.3)+seg(X(13)-17,44,X(13)-17,53,dark,2.3)+seg(X(17)+17,44,X(17)+17,53,dark,2.3);
  for (let x=8;x<=22;x++) {
    s+=label(x,465,x,19,[13,15,17].includes(x)?dark:shade,[13,15,17].includes(x)?700:400);
    for (let y=33;y<=42;y++) s+=dot(X(x),Y(y),1.65,'#bacacb','none');
  }
  for (let y=33;y<=42;y++) s+=mid(16,Y(y)+6,y,19,shade,400);
  s+=box(X(10),Y(40),10*step,5*step,'none','#6d8588',2);
  s+=seg(X(15),Y(40),X(15),Y(35),ink,3);
  const route=['16,35','18,35','18,37','17,38'];
  const remember=(k)=>stage!==0&&route.includes(k);
  const allowed=(n)=>!focus||n===focus;
  for(const [k,p] of map) for (const [l,q] of map){
    if (k>=l || !linked(p,q)) continue;
    const a=id.get(k), b=id.get(l);
    const port=a&&a===b&&allowed(a);
    const useful=remember(k)&&remember(l)&&Math.abs(route.indexOf(k)-route.indexOf(l))===1;
    const color=useful?rust:port?portInk[a-1]:'#b6c5c7';
    if(stage===0&&!port) continue;
    if (useful||port) s+=seg(X(p.x),Y(p.y),X(q.x),Y(q.y),paper,8);
    s+=seg(X(p.x),Y(p.y),X(q.x),Y(q.y),color,useful?5:port?4:2.35);
  }
  for(const [k,p] of map) {
    const n=id.get(k);
    const pin=n&&anchor[n-1]===k;
    const light=!allowed(n)&&!remember(k);
    const color=light?'#c0cccd':n?portInk[n-1]:remember(k)?rust:stage===0?'#c3ccce':'#536971';
    if(stage===2 && p.mark) s+=dot(X(p.x),Y(p.y),14.5,'none',p.mark===1?teal:blue,3.5);
    s+=dot(X(p.x),Y(p.y),pin?14:remember(k)||n?8:6.7,color,paper,2);
    if(pin) s+=mid(X(p.x),Y(p.y)+6.3,n,18,light?ink:paper,700);
  }
  return panel(628,478,'Columns 8 to 22, rows 33 to 42. Ten primes in the green strip make three ports. '+(stage===0?'Only strip edges are shown.':'The right square joins ports 1 and 2 outside the strip.'),s);
}

function letterMap(tiles) {
  const [a,b]=selectedPair(tiles);
  let t=svgText(22,36,'Port',23,ink,650)+mid(165,36,'Left',23,ink,650)+mid(297,36,'Right',23,ink,650);
  t+=seg(18,54,341,54,ink,1.75);
  [0,1,2].forEach(k=>{
    const y=88+54*k;
    if(k!==2) t+=box(260,y-21,74,42,hot,'none',0,6);
    t+=dot(46,y,17,portInk[k],'none')+mid(46,y+7,k+1,21,paper,700);
    [a,b].forEach((tile,j)=>{
      const group=decode(tile.letter).lists[3-j][k];
      t+=mid(j?297:165,y+9,group,28,j&&k!==2?rust:ink,700);
    });
  });
  t+=seg(18,236,341,236,ink,1.75);
  t+=svgText(18,279,'Why the two 2s?',24,ink,650);
  t+=svgText(18,313,'Jump two units right,',22);
  t+=svgText(18,343,'two up and diagonally',22);
  t+=svgText(18,373,'back into the strip.',22);
  t+=svgText(18,426,'(16,35)  →  (18,35)',23,rust,600);
  t+=svgText(18,459,'→  (18,37)  →  (17,38)',23,rust,600);
  return panel(364,478,'Three ports. The neighbours report groups 2 3 5 and 2 2 3.',t);
}
function plate(tiles) {
  return panel(1000,478,'The three ports and the two letters',pairMap(tiles)+letterMap(tiles).replace('<svg ','<svg x="636" y="0" '));
}
function sweepMap(tiles,s,R) {
  // Show only addresses. Dots inside the farms have been discarded.
  const step=56;
  const X=i=>40+step*i,Y=j=>75+(9-j)*step;
  let t=svgText(10,27,'Columns of squares',22,ink,650)+svgText(436,27,'r = 35, R = '+R,18,shade,500,'end');
  for(let i=0;i<=6;i++) t+=mid(X(i)+28,61,i,18,i===s.i?dark:shade,i===s.i?700:500);
  for(let j=4;j<=9;j++) t+=mid(18,Y(j)+34,j,18,shade);
  for (const {i,j} of tiles) {
    const here=i===s.i, done=i<s.i;
    t+=box(X(i)+1,Y(j)+1,54,54,here?dark:done?'#e5eeed':paper,here?'none':done?'#e5eeed':'#97abaf',1.3,2);
    if (j===7&&(i===2||i===3))
      t+=mid(X(i)+28,Y(j)+35,i===2?'L':'R',20,here?paper:ink,700);
  }
  t+=seg(X(s.i+1),Y(9),X(s.i+1),Y(4)+56,rust,3.5);
  for (const [j,ids] of s.right) {
    for(const [k,id] of ids.entries()) {
      const y=Y(j)+56-(k+1)*56/(ids.length+1);
      t+=dot(X(s.i+1),y,4.8,rust,paper,1.65);
    }
  }
  t+=box(40,442,16,16,'#e5eeed','#97abaf')+svgText(65,457,'Done',18);
  t+=box(152,442,16,16,dark)+svgText(177,457,'Just read',18);
  t+=dot(305,450,6,rust)+svgText(318,457,'Right port',18);
  return panel(460,477,'Seven columns. Column '+s.i+' just read, with '+[...s.right.values()].flat().length+' right ports. Dots indicate list positions.',t);
}
