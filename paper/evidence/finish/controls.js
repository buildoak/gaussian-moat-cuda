const $=s=>document.querySelector(s);
const dist=$('#distance'), answer=$('#answer'), map=$('#graph');
const colors={T:'#08776b',U:'#285c9d',V:'#b14420'};
const ink='#172f40';
const names=['T','U','V'];
const anchor=[599595644,609775515];
const length=4.02, x0=196, y0=39;
const xy=([x,y])=>[x0+x*length,y0-y*length];
const shift=([x,y],a,b)=>[x+a,y+b];
const label=([x,y],text,fill=ink,size=22)=>
  '<text x="'+x+'" y="'+y+'" fill="'+fill+'" font-size="'+size+'" text-anchor="middle" font-weight="650" stroke="#fff" stroke-width="4" paint-order="stroke">'+text+'</text>';
const circle=([cx,cy],r,fill,stroke='#fff',width=1)=>
  '<circle cx="'+cx+'" cy="'+cy+'" r="'+r+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+width+'"/>';
const path=(d,col,width,extra='')=>'<path d="'+d+'" fill="none" stroke="'+col+'" stroke-width="'+width+'" '+extra+'/>';
const headFraction=p=>p===1000?'184,848.000':'184,847.'+String(p).padStart(3,'0');
let exact=-1;
let second=false, k=41;
const scale=d=>((d-6)/1.2*100)+'%';
for(let j=40;j<=49;j++){
  const b=document.createElement('button');
  b.textContent=String(j);
  b.dataset.k=j;
  b.addEventListener('click',()=>{k=j;render();});
  $('#settings').append(b);
}
const labels=names.map((name,i)=>{
  const tick=branches.ends[i];
  const el=document.createElement('button');
  el.className='end';
  el.id='finish-'+name;
  el.style.setProperty('--pen',colors[name]);
  el.style.setProperty('--stop',tick/1e10+'%');
  el.innerHTML='<span class="letter">'+name+'</span><span class="digits">+'+String(tick).slice(0,6).replace(/^/,'0.')+'…</span><span class="outcome"></span><span class="ruler" aria-hidden="true"><span class="bar"></span></span>';
  el.addEventListener('click',()=>{exact=i;dist.value=Math.round(tick/1e9);render();});
  $('#rulers').append(el);
  return el;
});

function draw(fraction,finished,removed,limit){
  // Hit tests use integers. Floating point here locates ink only.
  const outer=855184848+fraction;
  const arc=(r,reverse=false)=>{
    const result=[];
    for(let j=0;j<=45;++j){
      const px=10*(reverse?45-j:j);
      const x=anchor[0]+(px-x0)/length;
      result.push([px,y0-(Math.sqrt(r*r-x*x)-anchor[1])*length]);
    }
    return result;
  };
  const rim=arc(outer), edge=arc(outer-limit,true);
  let s='<path d="M'+[...rim,...edge].join('L')+'Z" fill="#d4f1e9"/>';
  s+=path('M'+rim.join('L'),ink,2.1)+path('M'+edge.join('L'),'#549e8a',1.8,'stroke-dasharray="4 5"');
  const drawRoute=(route,pen,banned)=>{
    for(let j=1;j<route.length;++j){
      const a=xy(route[j-1]),b=xy(route[j]);
      if(banned && j===route.length-3){
        const [x,y]=[(a[0]+b[0])/2,(a[1]+b[1])/2];
        s+=path('M'+(x-5)+','+(y-5)+'l10,10m0,-10l-10,10','#b14420',3.8);
      } else {
        s+=path('M'+a+'L'+b,pen,3.3);
      }
    }
    for(const p of route)s+=circle(xy(p),4,pen);
  };
  for(const name of ['T','common','U','V']){
    const i=names.indexOf(name);
    const color=i===-1?ink:(removed&&name==='T'?'#8b999f':colors[name]);
    drawRoute(branches[name],color,name==='T'&&removed);
    if(i!==-1){
      const at=xy(branches[name].at(-1));
      s+=circle(at,8.5,finished[i]?color:'#fff',color,3.2);
      s+=label(shift(at,...[[18,-3],[18,-5],[15,25]][i]),name,color);
    }
  }
  const f=xy(branches.common[0]),g=xy(branches.common.at(-1));
  s+=circle(f,7.5,ink)+circle(g,7.5,ink);
  s+=label(shift(f,18,-3),'F')+label(shift(g,21,6),'G');
  s+=label(shift(xy([-13,-9]),-7,-16),'P',ink,18)+label(shift(xy([-7,-7]),5,25),'A',ink,18);
  s+=label([199,207],'20 jumps from F to T',colors.T,19);
  s+=label([199,237],'35 to U',colors.U,19);
  s+=label([199,267],'29 to V',colors.V,19);
  map.innerHTML=s;
}

function render(){
  const removed=$('#remove').checked;
  for(const kind of ['radius','length']){
    const on=(kind==='length')===second;
    $('#'+kind+'-mode').setAttribute('aria-pressed',String(on));
    $('#'+kind+'-panel').hidden=!on;
    $('#'+kind+'-guide').hidden=!on;
    $('#'+(kind==='radius'?'width':kind)+'-hint').hidden=!on;
  }
  const limit=Math.sqrt(second?k:40);
  for(const el of document.querySelectorAll('[data-k]'))
    el.setAttribute('aria-pressed',String(+el.dataset.k===k));
  $('#power').textContent='√'+k+(k===49?' = 7':' ≈ '+limit.toFixed(6));
  const choice=exact===-1 ? +dist.value*1e9 : branches.ends[exact];
  const value=exact===-1?headFraction(+dist.value):
    '184,847.'+String(branches.ends[exact]).slice(0,6)+'…';
  $('#width').textContent=value;
  dist.setAttribute('aria-valuetext',value+(exact<0?'':' exactly at '+names[exact]));
  // All three true limits lie strictly between their 10^-12 bounds.
  // Hence comparing floors is exact on the 10^-3 slider grid. For equality
  // buttons the three disjoint intervals order the limits strictly.
  const finished=branches.ends.map((n,i)=>
    (second?k>=branches.gaps[i].first:choice<=n) && !(removed&&i===0));
  for(const el of document.querySelectorAll('[data-at]')){
    el.setAttribute('aria-pressed',String(exact<0 && +el.dataset.at===+dist.value));
  }
  const cursor=second?scale(limit):choice/1e10+'%';
  labels.forEach((el,i)=>{
    el.classList.toggle('alive',finished[i]);
    el.style.setProperty('--cursor',cursor);
    el.style.setProperty('--stop',second?scale(branches.gaps[i].micro/1e6):branches.ends[i]/1e10+'%');
    el.disabled=second;
    el.setAttribute('aria-pressed',String(!second && exact===i));
    el.querySelector('.digits').textContent=second?(branches.gaps[i].micro/1e6).toFixed(6)+'…':
      '+0.'+String(branches.ends[i]).slice(0,6)+'…';
    el.querySelector('.outcome').textContent=removed && i===0?'No jump':
      !finished[i]?'Too short':!second && exact===i?'Just fits':'Crosses';
  });
  const good=names.filter((a,i)=>finished[i]);
  const reading=good.length===3?'All three routes cross.':good.length===2?
    'We can finish at '+good.join(' and ')+'.':good.length===1?
    'Only the route to '+good[0]+' crosses.':'None of these three routes crosses.';
  const extra=second?(k<42?' Even T falls short.':
    k<48?(removed?' T is close enough. Can we get there?':' Try taking away P to A.'):
    ' U now reaches the strip without visiting P.'):
    removed?' We never visit P on the way to U or V.':
    exact>=0?' The boundary itself counts.':' Try removing P to A.';
  answer.textContent=reading+extra;
  $('#exact').textContent=names.map((name,i)=>name+' gives 184,847.'+branches.ends[i]+'…').join('. ')+'.';
  draw(second?1:choice/1e12,finished,removed,limit);
}
$('#length-mode').addEventListener('click',()=>{second=true;render();});
$('#radius-mode').addEventListener('click',()=>{second=false;render();});
dist.addEventListener('input',()=>{exact=-1;render();});
$('#remove').addEventListener('change',render);
for(const btn of document.querySelectorAll('[data-at]')){
  btn.addEventListener('click',()=>{exact=-1;dist.value=btn.dataset.at;render();});
}
render();
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-finish-height',height:document.querySelector('main').offsetHeight},'*');
}
resize();
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
