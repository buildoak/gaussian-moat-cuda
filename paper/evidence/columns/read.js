const get=id=>document.getElementById(id);
const all=q=>Array.from(document.querySelectorAll(q));
const {P,Q,Z,U,V,one,two,layers}=data;
const ink='#172f40',green='#066c61',blue='#265797',red='#b74622',gray='#597282';
const X=x=>53+5.18*(x-420),Y=y=>437-5.18*(y-400);
const at=p=>X(p[0])+','+Y(p[1]);
const line=(p,q,c,w,dash='')=>'<path d="M'+at(p)+'L'+at(q)+'" fill="none" stroke="'+c+'" stroke-width="'+w+'" stroke-dasharray="'+dash+'" stroke-linecap="round"/>';
const dot=(p,r,c,s='white',w=1)=>'<circle cx="'+X(p[0])+'" cy="'+Y(p[1])+'" r="'+r+'" fill="'+c+'" stroke="'+s+'" stroke-width="'+w+'"/>';
const text=(p,dx,dy,t,c,side='middle')=>'<text x="'+(X(p[0])+dx)+'" y="'+(Y(p[1])+dy)+'" text-anchor="'+side+'" style="paint-order:stroke" stroke="white" stroke-width="4" fill="'+c+'">'+t+'</text>';
const gap=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
const name=([x,y])=>'('+x+', '+(60010000+y).toLocaleString('en-US')+')';
const use=(b,ok)=>b.setAttribute('aria-pressed',String(ok));
let gone=false;
const monitor=screenOfWalks(layers);
let pixel=false;
const chosen=()=>monitor.left[+get('pixelX').value].concat(monitor.right[+get('pixelY').value]);

function display(t){
  const x=+get('pixelX').value, y=+get('pixelY').value;
  let u=0;
  get('fields').innerHTML=monitor.bands(t).map(({index,length})=>{
    const rect=t<=29?[u,0,length,480]:[0,u,640,length];
    u+=length;
    return '<rect x="'+rect[0]+'" y="'+rect[1]+'" width="'+rect[2]+'" height="'+rect[3]+'" fill="'+monitor.color(t,index)+'"/>';
  }).join('');
  const a=x+.5,b=y+.5;
  const mark='M '+a+' 0 V 480 M 0 '+b+' H 640';
  get('crosshair').innerHTML='<path d="'+mark+'" stroke="#172f40" stroke-width="6"/><path d="'+mark+'" stroke="white" stroke-width="3"/>'+
    '<circle cx="'+a+'" cy="'+b+'" r="11" stroke="white" stroke-width="3"/>';
  const walk=chosen(),p=walk[t];
  const family=t<=29?monitor.left:monitor.right;
  const same=family.filter(row=>row[t<=29?t:t-30]===p).length*(t<=29?480:640);
  get('current').textContent='After '+t+' jumps your impala is at '+name(p)+'. '+same.toLocaleString('en-US')+
    ' walks visit that prime. Pixels start at (0, 0), top left.';
  get('pathlist').innerHTML=walk.map((q,i)=>'<li class="'+(i===t?'on':'')+'">'+name(q)+'</li>').join('');
}

function graph(limit,time,ok){
  const belt=gone?two:one;
  function colour(values,color){
    let d='M '+at([419.5,399.5]);
    for(const [i,h] of values.entries())d+=' V '+Y(h+.5)+' H '+X(420.5+i);
    return '<path d="'+d+' V '+Y(399.5)+' Z" fill="'+color+'"/>';
  }
  let s='<rect width="600" height="480" fill="white"/>'+colour(belt.B,'#f7cf94')+colour(belt.A,'#c9ebe2');
  for(const y of [405,428,451,478]){
    s+=line([420,y],[518,y],'#88a1ad',1,'2 6');
    s+=text([419,y],-4,6,y,gray,'end');
  }
  for(const x of [426,449,475,497,518])s+=text([x,400],0,34,x,gray);
  const steps=gone?layers:[[P],[Z],[Q]];
  const active=steps[time];
  for(let t=1;t<steps.length;t++){
    for(const a of steps[t-1])for(const b of steps[t]){
      if(gap(a,b)>40)continue;
      const soFar=ok&&t<=time;
      s+=line(a,b,soFar?blue:gray,soFar?3.3:2.2);
    }
  }
  if(gone)for(const [t,row] of steps.entries())for(const p of row)
    s+=dot(p,3.95,ok&&t<=time?blue:ink);
  if(gone&&ok&&pixel){
    const path=chosen();
    for(let i=1;i<path.length;i++)s+=line(path[i-1],path[i],green,3.4);
  }
  if(limit<518)s+='<rect x="'+X(limit+.5)+'" y="12" width="'+(X(518.5)-X(limit+.5))+'" height="427" fill="#dfE5e9" fill-opacity=".82"/>';
  s+=line([limit,400],[limit,481],red,2.7);
  for(const [p,k,c,dx,dy] of [[P,'P',green,-21,5],[Z,'Z',red,21,6],[Q,'Q',blue,-24,3],
    ...(gone?[[U,'U',red,19,17],[V,'V',red,19,0]]:[])]){
    const hidden=p[0]>limit,off=gone&&k==='Z';
    s+=dot(p,7.2,off?'white':hidden?'#8598a1':c,off?red:'white',1.8);
    if(off)s+=line([p[0]-1.35,p[1]+1.35],[p[0]+1.35,p[1]-1.35],red,2.7);
    s+=text(p,dx,dy,k,hidden?gray:c);
  }
  if(ok)for(const [i,p] of active.entries()){
    const picked=gone&&pixel&&chosen()[time]===p;
    s+=dot(p,8.4,'none',ink,2.5)+dot(p,5.9,gone&&pixel?monitor.color(time,i):'#ffdb56','white',1.3);
    if(picked)s+=dot(p,12.5,'none',ink,2.2);
  }
  if(!gone&&limit<459){
    s+='<g transform="translate(284 42)"><rect x="0" y="0" width="255" height="329" rx="10" fill="white" stroke="#b6c8d2"/>';
    s+='<text x="18" y="33" font-size="24" fill="#172f40">A closer look</text>';
    for(const x of [49,75])for(let y=446;y<=454;y++){
      const v=(454-y)*26+69;
      s+='<circle cx="'+x+'" cy="'+v+'" r="2.8" fill="#c0d0d6"/>';
    }
    s+='<path d="M49 277 L75 147 L49 69" stroke="'+(ok?ink:gray)+'" stroke-width="3.5" '+
      (ok?'':'stroke-dasharray="7 7" ')+'fill="none"/>';
    for(const [x,y,k,color,j] of [[49,277,'P',green,0],[75,147,'Z',ok?red:gray,1],[49,69,'Q',blue,2]]){
      s+='<circle cx="'+x+'" cy="'+y+'" r="9" fill="'+color+'"/><text x="'+(x-17)+'" y="'+(y+7)+'" fill="'+color+'" text-anchor="end">'+k+'</text>';
      if(ok&&time===j)s+='<circle cx="'+x+'" cy="'+y+'" r="13" stroke="'+ink+'" stroke-width="2.5" fill="none"/>';
    }
    s+='<g fill="'+ink+'"><text x="105" y="98">1 left</text><text x="105" y="125">3 up</text>';
    s+='<text x="105" y="209">1 right</text><text x="105" y="236">5 up</text></g>';
    s+='<text x="19" y="312" fill="'+(ok?green:red)+'">'+(ok?'Costs of 26 and 10':'Z is out of reach.')+'</text></g>';
  }
  get('board').innerHTML=s;
  get('desc').textContent='The right edge is x = '+limit+'. '+(gone?'Z has been erased. ':'Z is available if the edge permits. ')+
    (ok?'After '+time+' jumps the possible positions are '+active.map(name).join(' or ')+'.':'The entire belt through the wall has no available prime.');
}
function update(){
  const limit=+get('limit').value,end=gone?497:450;
  const ok=limit>=end;
  const step=+get('step').value,n=gone?49:2;
  get('width').textContent=String(limit);
  get('left').disabled=limit===449;get('right').disabled=limit===518;
  for(const b of all('[data-limit]'))use(b,+b.dataset.limit===limit);
  use(get('keep'),!gone); use(get('erase'),gone);
  get('decision').textContent=ok?(gone?'49 jumps.':'Two jumps.'):'No road.';
  get('decision').dataset.ok=ok?'yes':'no';
  get('reason').textContent=ok?(gone?
    'Every fastest walk goes down first. Watch where all 307,200 of them meet.':
    'Go one to the right and five up. Then one to the left and three up.'):
    'To get from green to white you have to land in the orange. Every available dot there is to the right of the wall.';
  get('trip').hidden=!ok;
  get('near').hidden=!gone;
  get('vga').hidden=!gone;
  get('screen').hidden=!pixel;
  get('pixels').textContent=pixel?'Hide the screen':'Show all 640 × 480 walks';
  get('pixels').setAttribute('aria-expanded',String(pixel));
  if(ok&&gone&&pixel)display(step);
  get('back').disabled=step===0||!ok;
  get('next').disabled=step===n||!ok;
  get('clock').textContent=step+' of '+n;
  for(const b of all('[data-step]'))use(b,+b.dataset.step===step);
  const row=gone?layers[step]:[[P],[Z],[Q]][step];
  get('position').textContent=ok?
    (row.length>1?row.length+' choices. ':'One position. ')+row.map(name).join(' or ')+'.':'';
  get('help').textContent=!ok?(end-limit===1?'Try giving me one more unit.':
    'How little room can you give me? Try moving the red line.'):
    gone?(step===30?'U to V. Four units straight up.':step===31?'Now they can part company again.':
      pixel?'Different primes get different colours. The ring marks your choice.':'Yellow marks all possible positions at this step.'):'Try erasing Z.';
  graph(limit,step,ok);resize();
}
function width(x){get('limit').value=x;update()}
function jump(k){get('step').value=k;update()}
function erase(e){
  if(e!==gone){gone=e;pixel=false;get('step').max=gone?49:2;get('step').value=0}
  update();
}
function coordinate(el,n){
  el.value=Math.max(0,Math.min(+el.max,Math.floor(n)||0));
}
get('pixels').onclick=()=>{
  pixel=!pixel;
  if(pixel&&+get('step').value===0)get('step').value=28;
  update();
};
get('display').onclick=e=>{
  const r=get('display').getBoundingClientRect();
  coordinate(get('pixelX'),(e.clientX-r.left)*640/r.width);
  coordinate(get('pixelY'),(e.clientY-r.top)*480/r.height);
  update();
};
for(const field of [get('pixelX'),get('pixelY')]){
  coordinate(field,+field.value);
  field.onchange=()=>{coordinate(field,+field.value);update()};
}
get('limit').oninput=update;get('step').oninput=update;
get('keep').onclick=()=>erase(false);
get('erase').onclick=()=>erase(true);
get('left').onclick=()=>width(+get('limit').value-1);
get('right').onclick=()=>width(+get('limit').value+1);
get('back').onclick=()=>jump(+get('step').value-1);
get('next').onclick=()=>jump(+get('step').value+1);
for(const b of all('[data-limit]'))b.onclick=()=>width(+b.dataset.limit);
for(const b of all('[data-step]'))b.onclick=()=>jump(+b.dataset.step);

function resize(){
  if(parent!==window)parent.postMessage({type:'moat-columns-height',
    height:Math.ceil(document.querySelector('main').getBoundingClientRect().height)},'*');
}
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
addEventListener('resize',resize);
addEventListener('load',resize);
for(const menu of all('details'))menu.addEventListener('toggle',resize);
get('step').value=0;
update();
