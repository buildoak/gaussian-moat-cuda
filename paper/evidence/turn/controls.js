const el=id=>document.getElementById(id);
const {layers,pair,rightmost}=diagram;
const reach=(a,b)=>(a[0]-b[0])**2+(a[1]-b[1])**2<=34;
let zoom=true;
const ink='#172f40', ok='#08776b', no='#b84c26', muted='#5b727e';
const size=()=>{
  if(window!==parent)parent.postMessage({type:'moat-turn-height',
    height:document.querySelector('main').offsetHeight},'*');
};
function redraw(){
  const m=Number(el('margin').value);
  const fence=-49,left=fence-m;
  const dx=zoom?12.7:4.71, origin=zoom?[46+69*dx,43-34*dx]:[361,54];
  const map=([x,y])=>[origin[0]+x*dx,origin[1]-y*dx];
  const line=(a,b,c,w,d='')=>'<path d="M'+a+'L'+b+'" stroke="'+c+'" stroke-width="'+w+'" stroke-dasharray="'+d+'" fill="none"/>';
  const dot=([x,y],r,c,b='white',w=1.5)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" stroke="'+b+'" stroke-width="'+w+'"/>';
  const text=(x,y,t,c=ink,anchor='middle',font=18)=>'<text x="'+x+'" y="'+y+'" text-anchor="'+anchor+'" font-size="'+font+'" fill="'+c+'" font-weight="650">'+t+'</text>';
  const Rect=(x,w,c)=>'<rect x="'+x+'" y="0" width="'+w+'" height="366" fill="'+c+'"/>';
  const X=map([fence,0])[0], L=map([left,0])[0];
  let content=Rect(0,L,'#fff1e8')+Rect(L,X-L,'#d6ede6')+Rect(X,448-X,'#edf3f5');
  content+=line([X,0],[X,366],ink,2);
  content+=line([L,0],[L,366],m?ok:ink,2.5,'3 4');
  content+=text(X+10,25,'Fence',ink,'start');
  const mark=L>=64?'end':'start';
  if(m)content+=text(L+(mark==='start'?9:-9),25,'Limit',ok,mark);
  const wins=new Map([[layers[0][0],1]]);
  let last=0;
  const start=zoom?34:0;
  for(let i=1;i<layers.length;i++){
    for(const q of layers[i]){
      let count=0;
      for(const p of layers[i-1]){
        if(!reach(p,q))continue;
        const inside=p[0]>=left&&q[0]>=left;
        if(inside)count+=wins.get(p);
        if(i<=start)continue;
        const c=!inside?no:wins.get(p)?ok:'#8097a1';
        content+=line(map(p),map(q),c,zoom?3.6:2.6,inside?'':'5 4');
      }
      wins.set(q,count);
      if(count)last=i;
    }
  }
  for(let i=start;i<layers.length;i++)for(const p of layers[i]){
    const [x,y]=map(p);
    const r=zoom?6.8:i===0||i===43?6.3:3.6;
    if(p[0]<left){
      const h=.75*r;
      content+=dot([x,y],r+1,'white','none',0)+line([x-h,y-h],[x+h,y+h],no,2.9)+line([x-h,y+h],[x+h,y-h],no,2.9);
    }else{
      const open=wins.get(p)>0;
      content+=dot([x,y],r,open?ok:'white',open?'white':muted,zoom?2:1.2);
    }
  }
  const tag=(i,x,y,t)=>{
    const p=layers[i][0], [u,v]=map(p);
    return text(u+x,v+y,t,p[0]<left?no:wins.get(p)>0?ok:muted);
  };
  if(zoom){
    content+=tag(34,23,5,'34')+tag(35,0,-15,'35')+tag(38,-26,6,'38');
    content+=tag(41,-3,26,'41')+tag(42,-23,9,'42')+tag(43,22,5,'Z');
  }else{
    content+=tag(0,-24,6,'E')+tag(43,23,11,'Z');
    content+=line(map(pair[0]),map(pair[1]),ink,2.5);
    for(const p of pair)content+=dot(map(p),4.7,ink);
    content+=text(419,53,'P')+text(424,82,'Q');
  }
  const n=wins.get(layers[43][0]);
  el('plot').innerHTML=content;
  el('plot').setAttribute('aria-label',(zoom?'Last nine jumps. ':'From E to Z. ')+m+' units of margin. '+n+' shortest walks fit.');
  el('number').textContent=String(n);
  el('status').dataset.open=String(n>0);
  el('units').textContent=m===1?'1 unit':m+' units';
  for(const b of document.querySelectorAll('button[data-m]'))b.setAttribute('aria-pressed',String(+b.dataset.m===m));
  el('turn').setAttribute('aria-pressed',String(zoom));
  el('all').setAttribute('aria-pressed',String(!zoom));
  el('caption').textContent= n===720?'All six endings fit. The two we just recovered go one unit farther left at jump 37.':
      n===480?'The impala lands right on the edge at jump 38. We can choose any of 120 openings and four of the six endings.':
      'We can follow a shortest walk through jump '+last+'. Jump '+(last+1)+' would take us outside the margin.';
  size();
}
for(let i=0;i<7;i++){
  const step=document.createElement('td'), gap=document.createElement('td');
  step.textContent=String(35+i);
  gap.textContent=String(-49-rightmost[i]);
  el('steps').append(step);
  el('bounds').append(gap);
}
el('turn').onclick=()=>{zoom=true;redraw();};
el('all').onclick=()=>{zoom=false;redraw();};
for(const b of document.querySelectorAll('button[data-m]')){
  b.onclick=()=>{el('margin').value=b.dataset.m;redraw();};
}
el('margin').oninput=redraw;
for(const detail of document.querySelectorAll('details'))detail.addEventListener('toggle',size);
if(window.ResizeObserver)new ResizeObserver(size).observe(document.querySelector('main'));
window.addEventListener('resize',size);
redraw();

// First list the paths in the same order we drew them. Then walk each
// path backwards. The price is decided before taking square roots.
let returning=[[layers[0][0]]];
for(const layer of layers.slice(1)){
  returning=returning.flatMap(p=>layer.filter(q=>reach(p.at(-1),q)).map(q=>p.concat([q])));
}
returning.forEach(p=>p.reverse());
function receipt(){
  const number=+el('which').value;
  const route=returning[number-1];
  const square=([x,y])=>(x+diagram.E[0])**2+(y+diagram.E[1])**2;
  const width=-49-Math.min(...route.map(p=>p[0]));
  const norms=[square(route[0])];
  for(const q of route.slice(1)){
    const old=norms.at(-1),n=square(q);
    norms.push(n);
    if(n<old&&el('retrace').checked)norms.push(old,n);
  }
  const count=norms.length-1;
  const X=i=>36+i*406/count;
  const Y=t=>181-2.48*t;
  const H=i=>Y(Math.sqrt(norms[i])-Math.sqrt(norms[0]));
  let money=0,streak=0,longest=0;
  let svg='';
  for(const h of [0,20,40,60]){
    svg+='<path stroke="#bdcbd0" d="M36 '+Y(h)+'h406"/>';
    svg+='<text x="29" y="'+(Y(h)+5)+'" text-anchor="end" font-size="16" fill="'+muted+'">'+h+'</text>';
  }
  for(let i=1;i<=count;i++){
    const paid=norms[i]<norms[i-1];
    if(paid){
      money++;
      longest=Math.max(longest,++streak);
      svg+='<path d="M'+X(i)+' 207v11" stroke="'+no+'" stroke-width="3.5"/>';
    }else streak=0;
    svg+='<path d="M'+X(i-1)+' '+H(i-1)+'L'+X(i)+' '+H(i)+'" stroke="'+(paid?no:ok)+'" stroke-linecap="round" stroke-width="3.4"/>';
  }
  for(const i of [0,count]){
    svg+='<circle cx="'+X(i)+'" cy="'+H(i)+'" r="4.6" fill="'+ink+'"/>';
    svg+='<text x="'+X(i)+'" text-anchor="middle" y="'+(H(i)-11)+'" font-size="16" font-weight="bold" fill="'+ink+'">'+(i?'E':'Z')+'</text>';
  }
  svg+='<text x="239" text-anchor="middle" y="240" font-size="16" fill="'+ink+'">'+count+' jumps</text>';
  el('name').textContent=number+' of '+returning.length;
  el('paid').textContent='$'+money+' in '+count+' jumps';
  el('series').textContent='At most '+longest+' payments in a row. The impala uses '+width+' units of the farm next door.';
  el('chart').innerHTML=svg;
  el('chart').setAttribute('aria-label','From Z to E. '+el('paid').textContent+'. '+el('series').textContent);
  size();
}
el('eleven').onclick=()=>{el('which').value='3';el('retrace').checked=false;receipt();};
el('fourteen').onclick=()=>{el('which').value='562';el('retrace').checked=false;receipt();};
el('which').oninput=receipt;
el('retrace').onchange=receipt;
receipt();
