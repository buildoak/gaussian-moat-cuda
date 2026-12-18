const el=id=>document.getElementById(id);
const ink='#163441', green='#006857', blue='#224d96', gold='#8a5000',
      pale='#e2edf5', grey='#88a1a6', dim='#cfdadc', red='#a83418', white='#fff';
const {layers,letters,p6,walks,traps,edges,goal,start}=data;
const X=layers[9][0], Y=layers[15][0];
const key=p=>p.join(','), xy=p=>'('+p.join(', ').replaceAll('-','−')+')';
const id=new Map(Object.entries(letters).map(([name,p])=>[key(p),name]));
const label=p=>id.get(key(p));
const named=p=>label(p)||xy(p);
const color=k=>k==='I'?gold:'ADE'.includes(k)?green:blue;
const close=([x,y],[a,b])=>(x-a)**2+(y-b)**2<=36;
const join=(a,b)=>key(a)+'/'+key(b);
const buttons=new Map(), kept=new Set();
const extra=p6.filter(p=>!label(p));
const on=p=>kept.has(key(p));
const available=p=>!buttons.has(key(p))||on(p);
const used=path=>path.filter(p=>buttons.has(key(p)));
let choices=[], index=0;
function change(p) {
  if(on(p))kept.delete(key(p));
  else kept.add(key(p));
  refresh(p);
}
function select(pred) {
  kept.clear();
  for(const p of p6)if(pred(p))kept.add(key(p));
  refresh();
}
function toggle(p) {
  const b=document.createElement('button'), k=label(p);
  b.textContent=named(p);
  b.dataset.dot=key(p);
  if(k) {
    b.style.setProperty('--hue',color(k));
    b.id='key'+k;
  }
  b.setAttribute('aria-label',(k?k+' ':'')+xy(p)+', keep this prime');
  b.addEventListener('click',()=>change(p));
  el(k?'letters':'extra').appendChild(b);
  buttons.set(key(p),b);
}
for(const p of [...Object.values(letters),...extra])toggle(p);
function erase(cut) {select(p=>!label(p)||!cut.includes(label(p)))}
for(const cut of Object.keys(traps)) {
  const b=document.createElement('button');
  b.textContent='Erase '+cut;
  b.dataset.cut=cut;
  b.addEventListener('click',()=>erase(cut));
  el('cuts').appendChild(b);
}
el('reset').onclick=()=>select(()=>true);
el('empty').onclick=()=>select(()=>false);
el('ab').onclick=()=>erase('AB');
el('ad').onclick=()=>select(p=>['A','D'].includes(label(p)));
el('others').onclick=()=>{
  const put=!extra.every(on);
  for(const p of extra)if(put)kept.add(key(p));else kept.delete(key(p));
  refresh();
};
el('slide').oninput=e=>{index=Number(e.target.value)-1;display()};
for(const [name,d] of [['left',-1],['right',1]])el(name).onclick=()=>{
  if(choices.length){index=(index+choices.length+d)%choices.length;display()}
};
const stroke=(p,q,c,w,dash='')=>'<line x1="'+p[0]+'" y1="'+p[1]+'" x2="'+q[0]+
  '" y2="'+q[1]+'" stroke="'+c+'" stroke-width="'+w+'" stroke-linecap="round"'+
  (dash?' stroke-dasharray="'+dash+'"':'')+'/>';
const dot=([x,y],r,c,edge=white,w=1.5)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+
  '" fill="'+c+'" stroke="'+edge+'" stroke-width="'+w+'"/>';
const txt=([x,y],s,c=ink,size=17,align='middle')=>'<text x="'+x+'" y="'+y+
  '" fill="'+c+'" font-size="'+size+'" font-weight="650" text-anchor="'+align+
  '" font-family="Arial, Helvetica, sans-serif">'+s+'</text>';
function cross([x,y],r=3.8) {
  return dot([x,y],r*1.8,red)+stroke([x-r,y-r],[x+r,y+r],white,2.8)+
    stroke([x-r,y+r],[x+r,y-r],white,2.8);
}
const here=[
  [[X,134]],
  [[[-10,67],43],[[-13,64],134],[[-8,61],225]],
  [[letters.I,43],[[-7,64],134],[letters.B,225]],
  [[letters.A,84],[letters.C,186]],
  [[letters.D,25],[letters.E,79],[letters.F,133],[letters.G,187],[letters.H,241]],
  [[[7,64],93],[[9,64],216]],
  [[Y,134]]
];
const stage=new Map();
for(const [i,rows] of here.entries())for(const [p,y] of rows)stage.set(key(p),[36+i*98,y]);
function scheme(path) {
  const active=new Set(), live=new Set(), usedDots=new Set();
  for(const w of choices)for(let j=9;j<15;j++){
    live.add(join(w[j],w[j+1]));
    if(w===path) {
      active.add(join(w[j],w[j+1]));
      usedDots.add(key(w[j]));usedDots.add(key(w[j+1]));
    }
  }
  let svg='';
  for(let i=0;i<7;i++)svg+=txt([i*98+36,295],9+i,ink,20);
  for(const level of [0,1,2])for(const [p,q] of edges) {
    if(!stage.has(key(p))||!stage.has(key(q)))continue;
    const pair=join(p,q);
    if((active.has(pair)?2:live.has(pair)?1:0)!==level)continue;
    svg+=stroke(stage.get(key(p)),stage.get(key(q)),[dim,grey,green][level],
      [2.2,3,6][level],!level?'5 5':'');
  }
  for(const [i,rows] of here.entries())for(const [p] of rows) {
    const pos=stage.get(key(p)),[x,y]=pos,k=label(p),end=i===0?'X':i===6?'Y':'';
    if(k) {
      const c=color(k);
      svg+='<g data-letter="'+k+'"><title>'+k+' '+xy(p)+(on(p)?' · erase':' · restore')+'</title>'+
        dot(pos,20,on(p)?c:white,on(p)?white:'#9ab1bc',2.4)+
        txt([x,y+8],k,on(p)?white:ink,24);
      if(!on(p))svg+=stroke([x-17,y+16],[x+17,y-16],red,3.7);
      svg+='</g>';
    } else if(end) svg+=dot(pos,21,ink)+txt([x,y+8],end,white,23);
    else svg+=dot(pos,9,usedDots.has(key(p))?green:ink);
  }
  el('scheme').innerHTML=svg;
}
el('scheme').addEventListener('click',e=>{
  const group=e.target.closest('[data-letter]');
  if(group)change(letters[group.dataset.letter]);
});
function map(x,scale) {
  const w=6*scale;
  return '<rect width="398" height="394" rx="6" fill="#f7f8f6"/>'+
    '<rect x="'+(x-w)+'" width="'+2*w+'" height="394" fill="'+pale+'"/>'+
    stroke([x,0],[x,394],grey,1.7,'6 5');
}
function ruler(x,y,s=9) {
  return stroke([x,y],[x+6*s,y],ink,2.4)+stroke([x,y-5],[x,y+5],ink,2)+
    stroke([x+6*s,y-5],[x+6*s,y+5],ink,2)+txt([x+6*s+14,y+6],'6');
}
function route(w) {
  const coord=([a,b])=>[236+a*9,369-(b-38)*9];
  const live=new Set();
  for(const path of choices)for(let i=1;i<path.length;i++)live.add(join(path[i-1],path[i]));
  let svg=map(236,9)+ruler(24,37);
  for(const [a,b] of edges)if(live.has(join(a,b)))
    svg+=stroke(coord(a),coord(b),'#b1c3c7',1.7);
  for(let i=1;i<w.length;i++)svg+=stroke(coord(w[i-1]),coord(w[i]),green,4.5);
  for(const p of w) {
    const [x,y]=coord(p), k=label(p);
    svg+='<g><title>'+xy(p)+'</title>'+
      (k?dot([x,y],10,color(k))+txt([x,y+5],k,white,14):dot([x,y],5.2,green))+'</g>';
  }
  for(const [u,z] of [[X,'X'],[Y,'Y']]){
    const a=coord(u);
    svg+=dot(a,12.5,ink)+txt([a[0],a[1]+5.5],z,white,16);
  }
  svg+=dot(coord(start),9,ink)+dot(coord(goal),9,ink)+txt([245,375],'P5',ink,17,'start')+
    txt([219,33],'P7',ink,17,'end');
  // Mark the order of the visits to the port in a separate caption.
  el('plot').innerHTML=svg;
  el('plot').setAttribute('aria-label','A shortest walk from P5 to P7 using '+
    used(w).map(label).join(', ')+' in that order on port 6.');
}
function enclosure() {
  const cut=Object.keys(traps).find(k=>[...k].every(c=>!on(letters[c])));
  if(!cut)throw Error('No enclosure covers this selection');
  // Every exit from this enclosure is closed. Extra erasures can shrink it.
  const room=traps[cut].filter(available), found=new Set([key(goal)]), q=[goal];
  for(const p of q)for(const v of room)
    if(!found.has(key(v))&&close(p,v)){found.add(key(v));q.push(v)}
  const coord=([a,b])=>[107+a*10,368-(b-50)*10];
  const missing=new Set();
  let exits=0,svg=map(107,10)+ruler(291,356,10);
  for(const [i,p] of q.entries()) {
    for(const v of q.slice(i+1))if(close(p,v))svg+=stroke(coord(p),coord(v),grey,2);
    for(const a of p6)if(!on(a)&&close(p,a)){
      missing.add(a);
      exits++;
      svg+=stroke(coord(p),coord(a),red,3.1,'4 4');
    }
  }
  for(const p of q)svg+=dot(coord(p),6.3,ink);
  svg+=dot(coord(goal),9.2,green)+txt([98,134],'P7',ink,17,'end');
  for(const a of missing)svg+='<g><title>'+named(a)+'</title>'+cross(coord(a))+'</g>';
  el('plot').innerHTML=svg;
  el('plot').setAttribute('aria-label',q.length+' reachable primes on the finish side. Every exit is blocked.');
  el('where').textContent='Start at the finish';
  el('note').textContent='You’ve taken away '+[...cut].join(', ')+'. The impala at P7 can now visit '+
    q.length+' primes, including the one it’s on. P5 isn’t one of them.';
  el('detail').textContent='All '+exits+' jumps out of this set land on '+missing.size+
    ' crossed-out primes. They are '+[...missing].map(named).sort().join(', ')+'. A longer detour won’t help.';
}
function display() {
  const w=choices[index], n=choices.length;
  el('walk').hidden=el('coordsBox').hidden=!n;
  el('legend').innerHTML=n?
    'Read left to right. Each line is a jump. <b>Green</b> traces your walk. Crossed dots are gone. Faint lines belong to walks you’ve lost.':
    'Try going from X to Y along the lines. The crossed dots are gone. Perhaps there’s a longer route?';
  scheme(w);
  if(!n){enclosure();return}
  el('where').textContent='On port 6 we visit '+used(w).map(label).join(' → ');
  el('note').textContent='Jump 9 brings us to X. Jump 15 takes us to Y. The drawing above stretches out these six jumps. The map shows the whole trip to scale.';
  el('detail').textContent='Try another walk. Watch which part changes.';
  el('walkId').textContent=(index+1)+' of '+n;
  el('slide').max=String(n);el('slide').value=String(index+1);
  el('coords').innerHTML=w.map((p,i)=>
    i+'. '+(label(p)?'<b>'+label(p)+' '+xy(p)+'</b>':xy(p))).join(' &nbsp; ');
  route(w);
}
function refresh(changed) {
  const previous=choices[index], n0=choices.length;
  choices=walks.filter(w=>w.every(available));
  index=Math.max(0,choices.indexOf(previous));
  if(changed&&on(changed)&&choices.length>n0) {
    const via=choices.findIndex(w=>w.some(p=>key(p)===key(changed)));
    if(via>=0)index=via;
  }
  const n=choices.length;
  for(const p of p6){
    const b=buttons.get(key(p));b.setAttribute('aria-pressed',String(on(p)));
    b.title=(label(p)?label(p)+' ':'')+xy(p)+(on(p)?' · erase':' · restore');
  }
  el('others').textContent=extra.every(on)?'Erase the other 21':'Keep the other 21';
  el('kept').textContent=kept.size+' of 30 kept';
  el('headline').classList.toggle('closed',!n);
  el('count').textContent=n?n+' shortest walks':'No way through';
  el('equation').textContent=n?'2 × '+n/8+' × 4  ·  19 jumps each':'Even in the whole plane';
  display();
}
select(p=>['A','D'].includes(label(p)));
if(parent!==window)new ResizeObserver(()=>parent.postMessage({
  type:'moat-thirty-height',height:Math.ceil(document.body.getBoundingClientRect().height)
},'*')).observe(document.body);
