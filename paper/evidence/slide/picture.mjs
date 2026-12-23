/* Identical geometry in print and on screen. Coordinate y increases upwards. */
export function panels(state){
  const ink='#111111',line='#CCCCCC',charcoal='#1D1D1D',left='#315978',right=charcoal,
        graphite='#787878',paper='white',band='#E7EBEF',gridRule='#D3D3D3';
  const {shown,left:L,right:R,pairs,pathI,pathO,byPrime}=state;
  const colour=n=>n==='C'?right:n==='D'?left:graphite;
  const x=n=>68+39*(n-18),y=n=>464-39*(n-28);
  const xy=([a,b])=>[x(a),y(b)];
  const text=(a,b,s,c=ink,w=500,z=22,anchor='middle') =>
    '<text x="'+a+'" y="'+b+'" text-anchor="'+anchor+'" font-size="'+z+'" font-weight="'+w+'" fill="'+c+'">'+s+'</text>';
  const circle=(a,b,r,c,other=paper,w=2) =>
    '<circle cx="'+a+'" cy="'+b+'" r="'+r+'" fill="'+c+'" stroke="'+other+'" stroke-width="'+w+'"/>';
  const rule=(a,b,u,v,col=line,w=1,dot='')=>
    '<path d="M'+a+' '+b+'L'+u+' '+v+'" fill="none" stroke="'+col+'" stroke-width="'+w+'"'+
    (dot?' stroke-dasharray="'+dot+'"':'')+'/>';
  const seg=(p,q,c,w)=>rule(...xy(p),...xy(q),c,w);
  const box=(a,b,u,v,col,stroke='none',w=1,dot='') =>
    '<rect x="'+a+'" y="'+b+'" width="'+u+'" height="'+v+'" fill="'+col+'" stroke="'+stroke+'" stroke-width="'+w+'"'+
    (dot?' stroke-dasharray="'+dot+'"':'')+'/>';
  const pa=JSON.stringify;
  let grid=box(0,0,655,562,paper);
  const project=(s)=>{grid+=s;};
  const pose=L.y===R.y?(L.y===30?'Start with the tiles aligned':'Lift both tiles by one unit'):
    L.y>R.y?'Lift the left tile by one unit':'Lift the right tile by one unit';
  project(text(330,27,pose,ink,600,24));
  const mapped=new Map();
  for (const g of L.entries.concat(R.entries))for(const p of g.points)mapped.set(pa(p),g.name);
  // The band of x-coordinates is five lattice sites wide. The rows
  // indicated by dashed boundaries depend on the chosen tile.
  for(let v=28;v<=38;v++){
    const l=v>=L.y-2&&v<=L.y+7,r=v>=R.y-2&&v<=R.y+7;
    if(l||r)project(box(x(23)-17,y(v)-19.5,190,39,l&&r?band:'url(#hatch)'));
    project(rule(x(18),y(v),x(32),y(v),gridRule,1));
    project(text(37,y(v)+7,v,ink,500,20,'end'));
  }
  for(let u=18;u<=32;u++){
    project(rule(x(u),y(28),x(u),y(38),gridRule,1));
    if([18,20,23,25,27,30,32].includes(u))project(text(x(u),504,u,ink,500,20));
  }
  for(const [t,c] of [[L,left],[R,right]]){
    project(box(x(t.x-2)-14,y(t.y+7)-14,379,379,'none',c,2,'7 7'));
    project(box(x(t.x),y(t.y+5),195,195,'none',c,1.9));
  }
  for(const [i,p] of shown.entries())for(const q of shown.slice(i+1)){
    const a=p[0]-q[0],b=p[1]-q[1];
    if(a*a+b*b<=4)project(seg(p,q,graphite,3.5));
  }
  for(const [walk,c] of [[pathI,left],[pathO,right]]){
    walk.slice(1).forEach((q,i)=>project(seg(walk[i],q,c,6)));
  }
  const norm=([a,b])=>a*a+b*b;
  for(const p of shown){
    const mark=norm(p)<=37**2?left:norm(p)>=46**2?right:null;
    if(mark)project(circle(...xy(p),14,paper,mark,3));
    project(circle(...xy(p),8.7,mapped.has(pa(p))?colour(mapped.get(pa(p))):mark||charcoal));
  }
  const labels={A:[24.15,28],B:[23.66,31],C:[25.58,31.88],D:[24,35.63],E:[24,37.31]};
  const names=new Set(mapped.values());
  const badge=(u,v,n)=>{
    project(box(x(u)-11,y(v)-12,22,24,paper));
    project(text(x(u),y(v)+8,n,ink,700,24));
  };
  for(const [n,[u,v]] of Object.entries(labels))if(names.has(n)){
    badge(u,v,n);
  }
  badge(19.22,31,'I');
  badge(29.76,36,'O');
  project(text(329,544,'Solid squares mark tiles. Dashed squares mark halos.',ink,500,21));
  let table=box(0,0,424,562,paper);
  const lineOf=s=>{table+=s;};
  const row=n=>107+(4-n)*86;
  lineOf(text(212,27,byPrime?'Match equal sets':'Match by position',ink,600,24));
  lineOf(text(61,71,'Left',ink,650,22));
  lineOf(text(363,71,'Right',ink,650,22));
  for(const {a,b,same} of pairs){
    const falseSpan=!same&&(a.i&&b.o||a.o&&b.i);
    const p=row(a.number),q=row(b.number);
    if(falseSpan) lineOf(box(4,p-33,416,66,band));
    lineOf(rule(147,p,277,q,same?left:falseSpan?right:graphite,falseSpan?4:2,same?'':'7 7'));
    if(!same){
      lineOf(circle(212,(p+q)/2,18,falseSpan?band:paper,'none'));
      lineOf(text(212,(p+q)/2+9,'×',ink,700,29));
    }
  }
  for(const [t,off] of [[L,0],[R,1]])for(const a of t.entries){
    const z=row(a.number),cx=off?309:115;
    const col=colour(a.name),active=a.i||a.o;
    lineOf(text(off?380:44,z+8,a.number,ink,600,23));
    lineOf(circle(cx,z,23,active?col:paper,col,2));
    lineOf(text(cx,z+9,a.name,active?paper:ink,700,25));
  }
  lineOf(rule(4,420,420,420));
  lineOf(text(212,458,'I reaches D on the left.',ink,600,22));
  lineOf(text(212,495,'C reaches O on the right.',ink,600,22));
  lineOf(text(212,544,'There is no jump from D to C.',ink,600,22));
  const hatch='<defs><pattern id="hatch" width="10" height="10" patternUnits="userSpaceOnUse">'+
    '<path d="M-1 1L1 -1M0 10L10 0M9 11L11 9" stroke="#999999" stroke-width="1.5"/>'+
    '</pattern></defs>';
  const font='font-family="Arial, Helvetica, sans-serif"';
  const fig=(name,details,width,guts)=>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '+width+' 562" '+font+' role="img">'+
    '<title>'+name+'</title><desc>'+details+'</desc>'+guts+'</svg>';
  const spots='The left tile starts at (20, '+L.y+'), the right at (25, '+R.y+'). '+
    'The inner walk runs from (20, 31) to (26, 35). The outer walk runs from (26, 31) to (29, 36).';
  const contents='Facing ports from the bottom. Left '+L.entries.map(p=>p.name).join(', ')+
    '. Right '+R.entries.map(p=>p.name).join(', ')+'. '+
    (state.inferred?'Incorrectly joining D to C would give a crossing.':'No crossing from these two tiles.');
  return {
    grid:fig('Two tiles between radii 35 and 48',spots,655,hatch+grid),
    table:fig('Port numbers and names',contents,424,table),
    both:fig('A false crossing after sliding one tile',spots+' '+contents,1104,
      hatch+'<rect width="1104" height="562" fill="white"/>'+grid+rule(660,9,660,551)+ '<g transform="translate(680 0)">'+table+'</g>')
  };
}
