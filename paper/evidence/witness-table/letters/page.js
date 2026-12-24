const el=k=>document.getElementById(k);
const press=(k,on)=>el(k).setAttribute('aria-pressed',String(on));
let extra=false,far=false,small=false,zoomed=false,point=-1;
const cache=[];
const current=()=>{
  const j=Number(far)+2*Number(small);
  return cache[j]??(cache[j]=compute(data[j]));
};
const count=n=>n.toLocaleString('en-US');
function nameOf(n){
  const m=current();
  if(n<4||n>=m.letters[0].slots.length+4)return '';
  const pts=m.letters[0].slots[n-4].pts;
  for(const [p,c] of [[m.a,far?'A':'P'],[m.b,far?'C':'Q']])
    if(pts.some(q=>id(q)===id(p)))return ' ('+c+')';
  return '';
}
function renderBytes(m,n){
  const box=el('bytes');
  if(!el('envelope').open){box.replaceChildren();return}
  const values=m.letters[Number(extra)].bytes;
  if(!box.children.length){
    let s='';
    values.forEach((b,i)=>{
      if(i%8===0)s+='<span>'+i+'</span>';
      s+=`<button data-address="${i}" tabindex="-1"${m.changed.includes(i)?' class="mark"':''}
        aria-label="Byte ${i} is ${b}">${b}</button>`;
    });
    box.innerHTML=s;
  }
  box.querySelector('[aria-current]')?.removeAttribute('aria-current');
  const target=box.querySelector('[data-address="'+n+'"]');
  target.setAttribute('aria-current','true');
  const a=box.getBoundingClientRect(),b=target.getBoundingClientRect();
  if(b.top<a.top||b.bottom>a.bottom)box.scrollTop+=b.top-a.top-box.clientHeight/2;
}
function read(n,focus=true){
  const m=current();
  const a=m.letters[0].bytes[n],b=m.letters[1].bytes[n];
  point=focus?n:-1;
  el('offset').value=String(n);
  const row=m.letters[0].slots[n-4];
  let line=address(m,n)+nameOf(n)+'. ';
  if(row)line+='Group ';
  line+=a===b?a+' in both letters.':a+' becomes '+b+'.';
  if(row&&focus) {
    const first=row.pts[0];
    line+=' First dot at ('+first.join(', ')+') from the corner.';
    if(zoomed)zoomed=false;
  }
  el('line').textContent=line;
  renderBytes(m,n);
  map();
}
function map(){
  const m=current();
  press('zoom',zoomed);
  el('zoom').textContent=zoomed?'Whole farm':'Look closer';
  el('graph').innerHTML=graph(m,extra,zoomed,zoomed?-1:point);
  const row=m.letters[0].slots[point-4];
  el('caption').textContent=(zoomed?'Just around the diamond. ':'Green shading marks the strips. ')+
    (row&&!zoomed?'Rings mark the selected port. ':'')+
    (far?'A is green. C is ten units above it.':'P is green. Q is blue.');
  resize();
}
function render(){
  const m=current(),z=far?'Z′':'Z';
  const [old,plus]=m.letters;
  const size=m.field.side;
  for(const [k,state] of Object.entries({first:!far,other:far,big:!small,small,allow:extra}))press(k,state);
  el('allow').textContent=(extra?'Remove ':'Add ')+z;
  el('title').textContent='A farm of side '+size;
  const xy=m.field.corner.map((a,k)=>m.field.z[k]+a);
  el('location').textContent=z+' = ('+xy.join(', ')+')';
  const head='<thead><tr><th></th><th>Primes</th><th>With '+z+'</th></tr></thead>';
  const rows=['Dots','Jumps','Groups','Reported groups','Ports'];
  const stats=r=>[...r.stats,r.slots.length];
  el('stats').dataset.extra=String(extra);
  el('stats').innerHTML=head+'<tbody>'+rows.map((item,j)=>'<tr><th scope="row">'+item+
      '</th><td>'+count(stats(old)[j])+'</td><td>'+count(stats(plus)[j])+'</td></tr>').join('')+'</tbody>';
  el('result').textContent=(extra?'There is a road. ':'No road. ')+
    (small?m.changed.length+' bytes differ.':'All 256 bytes agree.');
  el('result').className=extra?'r':'g';
  el('why').textContent=small?
    (far?'A is in two strips. Both entries for A change from 3 to 2. The port containing C already had a 2. Here we see 42 of the 204 primes.':
      'Read 7 and 14. Different numbers become equal. Now read 5 and 11. Both belong to a third group which simply got a new number.'):
    (far?'One isolated prime on one side, a group of 204 on the other. None of them touches a strip.':
      'Neither prime can reach a strip. Even if I join them through the diamond, neither gets into my letter.');
  const shortcuts=small?(far?[5,9,10]:[7,14,5,11]):[0,4,228,255];
  el('short').innerHTML=shortcuts.map(n=>' <button data-address="'+n+'">'+n+nameOf(n)+'</button>').join('');
  el('bytes').replaceChildren();
  const n=point<0?shortcuts[0]:point;
  const z0=zoomed;
  read(n,point>=0);
  if(z0){zoomed=true;map()}
}
function select(tiny,second){
  small=tiny;far=second;point=-1;zoomed=false;render();
}
el('first').onclick=()=>select(small,false);
el('other').onclick=()=>select(small,true);
el('big').onclick=()=>select(false,far);
el('small').onclick=()=>select(true,far);
el('allow').onclick=()=>{extra=!extra;render()};
el('zoom').onclick=()=>{zoomed=!zoomed;map()};
el('envelope').ontoggle=()=>{renderBytes(current(),Number(el('offset').value));resize()};
el('offset').onchange=()=>{
  const n=Number(el('offset').value);
  read(Number.isInteger(n)&&n>=0&&n<=255?n:0);
};
el('more').onclick=()=>read((Number(el('offset').value)+1)%256);
el('less').onclick=()=>read((Number(el('offset').value)+255)%256);
for(const key of ['bytes','short'])el(key).onclick=e=>{
  const t=e.target.closest('button[data-address]');
  if(t)read(Number(t.dataset.address));
};
function guess(){
  const raw=el('guess').value.trim();
  if(!/^\d{1,32}$/.test(raw)||BigInt(raw)===0n){
    el('trial').textContent='Use a positive integer.';
    return;
  }
  const t=testSize(BigInt(raw));
  el('trial').textContent='Z is at ('+t.x+', '+t.y+') from the corner. '+
    (t.z!=='inside'?'Z itself is on the '+t.z+' strip. Try again.':
    'Z is off the strips. P is '+t.p+'. Q is '+t.q+'. '+(t.ok?'That works! Try the smaller farm.':'Try again.'));
  el('trial').className=t.ok?'g':'';
}
el('try').onclick=guess;
el('guess').onkeydown=e=>{if(e.key==='Enter')guess()};
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-twins-height',
    height:Math.ceil(document.querySelector('main').getBoundingClientRect().height)+2},'*');
}
window.addEventListener('resize',resize);
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
guess();
render();
