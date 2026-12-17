const id=x=>document.getElementById(x);
const choices=[...document.querySelectorAll('[data-case]')], modes=[...document.querySelectorAll('[data-from]')];
let m,walk,level=-1,timer,targets;
const finished=()=>level===m.waves.length-1;
function configure(which,origin,reset=false){
  clearTimeout(timer);
  const preserve=!reset && m && m.origin===origin && (origin || (which<2 && m.which<2));
  const solved=m && finished() && !reset;
  m=model(which,origin);
  level=solved?m.waves.length-1:-1;
  if(!preserve)walk=[m.route[0]];
  choices.forEach((b,i)=>b.setAttribute('aria-pressed',String(i===which)));
  modes.forEach((b,i)=>b.setAttribute('aria-pressed',String(i===Number(origin))));
  id('inner').textContent='Inner band '+m.lo+'–'+(m.lo+2);
  id('outer').textContent='Outer band '+(m.hi-2)+'–'+m.hi;
  options(id('seed'),m.seeds,walk[0]);
  render();
}
function options(select,points,selected){
  select.replaceChildren(...points.map((p,i)=>new Option(point(p),i,false,p===selected)));
  if(!points.length)select.add(new Option('None',''));
}
// The ruler compares a fixed point with the two possible target bands.
function ruler(){
  const shifted=m.which===2;
  const a=44, b=shifted?49:48;
  const x=r=>round(22+(r-a)*286/(b-a));
  const lo=shifted?46:m.hi-2, hi=shifted?48:m.hi;
  const c=shifted?teal:blue;
  const f=x(Math.sqrt(2053));
  let s=stroke('M'+x(lo)+',34H'+x(hi)+'V53H'+x(lo)+'Z',c,1.2,shifted?'#d0eee6':'#d5e5fa');
  s+=line([x(a),53],[x(b),53],muted,1.2);
  for(let i=a;i<=b;i++)s+=line([x(i),53],[x(i),59],muted)+label(x(i),76,i,muted,15,'middle');
  s+=line([f,25],[f,52],rust,2.4)+circle([f,43],4,rust);
  s+=label(f,17,shifted?'Origin limit ≈ 45.31':'r ≈ 45.31',rust,15,'middle',700);
  s+=label(306,17,shifted?'Inner band':'Outer band',c,15,'end',700);
  return wrap(330,82,'Radius 45.31 and the '+(shifted?'inner':'outer')+' band from '+lo+' to '+hi,s);
}
function render(){
  const manual=level<0, done=finished(), current=walk.at(-1);
  document.querySelector('.selects').hidden=!manual;
  id('ruler').hidden=!done;
  if(done) id('ruler').innerHTML=ruler();
  id('jump').hidden=!manual;
  id('reset').hidden=done;
  const seen=new Set(manual?walk:m.waves.slice(0,level+1).flat());
  const route=manual?walk:done?m.route:[];
  const next=m.route[m.route.indexOf(current)+1];
  targets=m.neighbors.get(current);
  const pick=targets.includes(next)?next:targets.find(p=>!seen.has(p));
  options(id('landing'),targets,pick);
  id('landing').disabled=!manual||!targets.length;
  id('seed').disabled=m.origin||!manual;
  id('jump').disabled=!manual||!targets.length;
  id('solve').textContent=manual?(m.origin?'Flood from 0':'Flood all '+m.seeds.length):done?'Walk again':'Finish now';
  id('solve').setAttribute('aria-label',manual?(m.origin?'Flood from the origin':'Flood all '+m.seeds.length+' inner primes'):id('solve').textContent);
  document.querySelector('.key .start').hidden=m.origin;
  document.querySelector('.key .here').textContent=manual?'Impala':m.origin?'':'Route';
  document.querySelector('.key .here').classList.toggle('route',done);
  document.querySelector('.key .here').hidden=!manual&&(!done||m.origin);
  document.querySelector('.key .next').hidden=!manual;
  const number=seen.size-(m.origin?1:0);
  const alt='Gaussian primes in one octant. '+number+' reached. '+(manual?'At '+point(current)+'. Next jumps to '+targets.map(point).join(' or '):done?(m.end?'Outer band reached.':'Outer band unreachable.'):'Searching.');
  id('map').innerHTML=wrap(460,360,alt,view(m,seen,route,manual?current:null));
  if(!manual&&!done)return;
  let header,count,message,math;
  if(manual){
    const win=walk.some(p=>m.outer.includes(p));
    header=win?'Across!':targets.length?'One jump at a time.':'Stuck already.';
    count=(walk.length-1)+' jump'+(walk.length===2?'':'s')+' · '+point(current)+' · r ≈ '+radius(current);
    message=win?(m.which===0?'Move the outer radius from 47 to 48. Keep the impala exactly where it is.':
      'Now start at the origin. How does the impala get to the start of this crossing?'):
      !targets.length?'This prime has no neighbour here. Try another start or flood them all.':
      m.which===1&&current===tip?'One extra unit. The impala misses the outer band. Could a different route work?':
      'Pick a landing or keep pressing Jump. Aim for the outer band.';
    math=m.origin?'Flood finds every prime reachable from (0, 0).':
      'Flood starts at all '+m.inner.length+' inner primes and stays in the annulus.';
  }else{
    header=m.origin?(m.end?'Across from the origin.':m.which===2?'Can’t even get in.':'The origin falls short.'):summary(m)[0];
    count=m.origin?'92 reachable primes · 1 octant':m.inner.length+' starts · '+m.all.length+' of '+m.ring.length+' primes reached';
    message=m.origin?[
      'The impala can get to (17, 42). Move the outer radius out by one.',
      'Same 92 primes. The outer band now starts at 46. Even the farthest prime misses it.',
      'The impala stops at (17, 42). The crossing starts at (19, 44). Two right, two up. Too far.'
    ][m.which]:[
      'Seven jumps from (15, 32) to (17, 42). Move the outer radius out by one.',
      'Same 9 starts. Same 34 primes. The outer band now starts at 46. Every route falls short.',
      'Five jumps from (19, 44). One small problem. How does the impala get there from the origin?'
    ][m.which];
    math=m.which===2?(m.origin?'Squared jump 2² + 2² = 8 > 4.':'From the origin, the impala stops at (17, 42), just short of 46.'):'(17, 42)  ·  45² < 2053 < 46²';
  }
  id('headline').textContent=header;
  id('count').textContent=count;
  id('message').textContent=message;
  id('math').textContent=math;
}
function flood(){
  clearTimeout(timer);
  if(finished()){configure(m.which,m.origin,true);return;}
  if(level>=0||matchMedia('(prefers-reduced-motion: reduce)').matches){
    level=m.waves.length-1;render();return;
  }
  id('headline').textContent='One more jump…';
  id('count').textContent=m.origin?'From the origin':'From all '+m.inner.length+' inner primes';
  id('message').textContent='Each wave adds the primes one more jump can reach.';
  id('math').textContent='';
  function step(){
    level++;render();
    if(!finished())timer=setTimeout(step,m.origin?65:195);
  }
  step();
}
choices.forEach((button,i)=>button.onclick=()=>configure(i,m.origin));
modes.forEach((button,i)=>button.onclick=()=>configure(m.which,Boolean(i)));
id('seed').onchange=()=>{walk=[m.seeds[Number(id('seed').value)]];render()};
id('jump').onclick=()=>{
  const p=targets[Number(id('landing').value)];
  if(level<0&&p&&m.neighbors.get(walk.at(-1)).includes(p)){walk.push(p);render();}
};
id('solve').onclick=flood;
id('reset').onclick=()=>configure(m.which,m.origin,true);
configure(0,false,true);
// Leave the hand-picked walk above alone. Keep the scale and the width
// fixed down here so a prime which stays in the ring never moves.
function slide(){
  const band=model(-1,false,Number(id('shift').value));
  const last=band.route.at(-1);
  const title=band.end?'Across.':'A moat.';
  id('where').textContent=band.lo+' · Outer radius '+band.hi;
  id('shift').setAttribute('aria-valuetext',band.lo+' to '+band.hi);
  const graph=view(band,new Set(band.all),band.route);
  id('moving').innerHTML=wrap(460,354,'Primes between radii '+band.lo+' and '+band.hi+'. '+title,graph);
  const fact=band.end?'A shortest crossing takes '+(band.route.length-1)+' jumps.':
    'The red path gets as far from zero as possible.';
  id('shift-result').innerHTML='<h2>'+title+'</h2><p>'+band.inner.length+' starts · '+
    band.all.length+' of '+band.ring.length+' primes reached</p><p>'+fact+
    ' We finish at '+point(last)+', radius '+radius(last)+'. The outer band begins at '+(band.hi-2)+'.</p>';
}
id('shift').oninput=slide;
slide();
if(parent!==window) new ResizeObserver(()=>parent.postMessage({
  type:'moat-four-height',height:Math.ceil(document.body.getBoundingClientRect().height)
},'*')).observe(document.body);
