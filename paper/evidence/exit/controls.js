const byID=id=>document.getElementById(id);
const dots=data.sites;
const primes=dots.filter(p=>p.name);
const point=Object.fromEntries(primes.map(p=>[p.name,p]));
const locate=(x,y)=>dots.findIndex(p=>p.x===x&&p.y===y);
const screen=({x,y})=>[344+20*x,164-20*y];
const comma=n=>BigInt(n).toLocaleString('en-US');
const label=n=>String(n).replace('-','−');
const tip=data.tip;
const input=byID('k'),site=byID('site'),map=byID('map');
const ink='#172f40',mint='#e8f4f1',pale='#d4dfe2',muted='#526d79',green='#08776b',red='#a03e20';
const dot=([x,y],r,c,extra='')=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" '+extra+'/>';
const line=([x,y],[a,b],stroke,width)=>'<line x1="'+x+'" y1="'+y+'" x2="'+a+'" y2="'+b+'" stroke="'+stroke+'" stroke-width="'+width+'"/>';
const text=([x,y],s,c,size=18,weight=400)=>'<text text-anchor="middle" x="'+x+'" y="'+(y+6)+'" fill="'+c+'" font-size="'+size+'" font-weight="'+weight+'">'+s+'</text>';
const buttons=[...document.querySelectorAll('button')];
for(const p of primes.concat(dots.filter(p=>!p.name))){
  const opt=document.createElement('option');
  opt.value=dots.indexOf(p);
  opt.textContent=(p.name||'Site')+'  ('+label(p.x)+', '+label(p.y)+')';
  site.append(opt);
}
function story(k){
  if(k<26)return ['T is alone.','Its nearest prime is C. One left and five down costs 1² + 5² = 26.'];
  if(k<40)return ['No way in.','T can get to C, then B, then A. These four are the entire component. Try 40.'];
  if(k<50)return ['One way in.','Every walk from outside to T must go from P to A. Six right and two up costs 6² + 2² = 40.'];
  return ['Two ways in.','Now Q can get to C, five left and five up. Whether we can reach Q from our starting point is a separate question.'];
}
function render(){
  const k=Number(input.value);
  const at=dots[Number(site.value)];
  const covered=dots.filter(p=>p.min<=k);
  const n=covered.filter(p=>p.name).length;
  byID('value').textContent='K = '+k;
  input.setAttribute('aria-valuetext','K equals '+k+', jump length '+Math.sqrt(k).toFixed(3));
  for(const b of buttons)b.setAttribute('aria-pressed',String(Number(b.textContent)===k));
  const [main,detail]=story(k);
  byID('result').textContent=main;
  byID('reason').textContent=detail;
  byID('count').textContent=covered.length+' sites in the four disks. '+n+' primes and '+(covered.length-n)+' composites.';
  let s='';
  for(const c of 'ABCT')s+=dot(screen(point[c]),Math.sqrt(k)*20,mint);
  for(const v of [-12,-8,-4,0,4]){
    const [x,y]=screen({x:v,y:v});
    s+=line([x,16],[x,462],pale,v===0?2:1)+line([44,y],[503,y],pale,v===0?2:1);
    s+=text([x,481],label(v),muted)+text([20,y],label(v),muted);
  }
  for(const p of dots)if(!p.name){
    const yes=p.min<=k;
    s+=dot(screen(p),yes?2.9:1.9,yes?'#87a4a9':'#d1dcdf');
  }
  for(const [ab,d] of data.links){
    if(d>k)continue;
    const a=screen(point[ab[0]]), b=screen(point[ab[1]]);
    const entry=ab[1]==='Q'||ab[1]==='P';
    s+=line(a,b,ab[1]==='Q'?red:ab[1]==='P'?green:ink,entry?6:3);
  }
  for(const p of primes){
    const color=p.name==='P'?green:p.name==='Q'?red:ink;
    const yes=p.min<=k;
    s+=dot(screen(p),15,yes?color:'white','stroke="'+(yes?'white':muted)+'" stroke-width="2"'+(yes?'':' stroke-dasharray="4 4"'));
    s+=text(screen(p),p.name,yes?'white':muted,19,700);
  }
  s+=dot(screen(at),at.name?19:7,'none','stroke="#c95d14" stroke-width="3"');
  for(const [i,p] of dots.entries())s+=dot(screen(p),10,'transparent','data-point="'+i+'"');
  byID('drawing').innerHTML=s;
  byID('coords').textContent=(at.name?at.name+' = ':'')+'('+comma(tip[0]+at.x)+', '+comma(tip[1]+at.y)+')';
  byID('number').textContent='Norm '+comma(at.n)+(at.d?' = '+comma(at.d)+' × '+comma(BigInt(at.n)/BigInt(at.d)):'. This is prime.');
  const inside=at.min<=k;
  byID('status').textContent=at.min===0?'One of the four primes.':(inside?'Inside':'Outside')+' the disks. Nearest centre at squared distance '+at.min+'.';
  resize();
}
function choose(i){
  if(i>=0 && i<dots.length){site.value=String(i);render();}
}
input.addEventListener('input',render);
for(const b of buttons)b.addEventListener('click',()=>{input.value=b.textContent;render();});
site.addEventListener('change',render);
map.addEventListener('click',e=>{
  const target=e.target.closest('[data-point]');
  if(target)choose(Number(target.getAttribute('data-point')));
});
map.addEventListener('keydown',e=>{
  const step={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,1],ArrowDown:[0,-1]}[e.key];
  if(!step)return;
  e.preventDefault();
  const p=dots[Number(site.value)];
  choose(locate(p.x+step[0],p.y+step[1]));
});
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-exit-height',height:document.querySelector('main').offsetHeight},'*');
}
window.addEventListener('resize',resize);
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
byID('live').hidden=false;
byID('live').style.display='';
choose(dots.indexOf(point.P));
