// All indices here refer to road.csv before any erasure.
const $=id=>document.getElementById(id);
const all=q=>Array.from(document.querySelectorAll(q));
let mode='road',erased=false,removed=false,goal='H',change='none';
function outcome(kind,head,line,details,after){
  $('decision').dataset.mark=kind;
  $('count').textContent=head;
  $('reason').textContent=line;
  $('model').textContent=details;
  $('note').textContent=after;
}

function show(){
  const i=Number($('which').value);
  const point=mode==='road'?road[i]:mode==='edge'?tip:mode==='bill'?road[0]:goals(road)[goal];
  const [mx,my]=west(point);
  $('here').setAttribute('cx',mx);
  $('here').setAttribute('cy',my);
  for(const b of all('[data-mode]')){
    const active=b.dataset.mode===mode;
    b.setAttribute('aria-pressed',active);
    $(b.dataset.mode).hidden=!active;
  }
  if(mode==='road'){
    const m=shortcut(road,i);
    const left=fmt(i-1),now=fmt(i),right=fmt(i+1);
    $('chosen').textContent=now;
    $('which').setAttribute('aria-valuetext','Landing '+now);
    $('back').disabled=i===1;
    $('ahead').disabled=i===road.length-2;
    $('view').innerHTML=closeup(m,prime,erased);
    $('key').textContent='Square '+left+' · '+(erased?'cross':'hollow dot')+' '+now+
      ' · destination '+right+'. Grey dots are other primes.';
    $('erase').textContent=erased?'Put it back':'Try erasing '+now;
    const sketch=m.ok?'That saves a jump.':'Too far.';
    const why=erased&&m.ok?'The two searches met here. You can go straight across the join.':
      erased?'You’d need a squared length of '+m.cost+'. The most I can give you is 36.':
      'Try the dashed line instead of the two blue jumps.';
    outcome(erased?m.ok?'yes':'no':'',
      erased?sketch:'Go from '+left+' to '+right+' in one jump?',why,
      'Change in coordinates '+pair([m.x,m.y])+'. Squared length '+m.cost+'.',
      'Prices on the three dots, in order. '+[i-1,i,i+1].map(t=>fmt(price(t))).join(' → ')+'.');
  }else if(mode==='edge'){
    $('view').innerHTML=westTip(matrix,removed);
    $('key').textContent='The disk about W. Each small dot marks a lattice site within six units.';
    $('shave').textContent=removed?'Put X back':'Take out X';
    outcome(removed?'no':'yes',removed?'We’ve broken the proof.':'All 113 squares are covered.',
      removed?'A jump from W can leave the coloured paper. The fact that X is composite is no help in the geometry test.':
        'Once we know that we stayed on the paper we can use arithmetic. To exclude X all we have to do is divide by five.',
      'The norm at X is 5 × 878,993,801,019,505.',
      'W is '+pair(tip)+'. Subtract six from the first coordinate to get X.');
  }else if(mode==='bill'){
    const t=testPrices(change);
    const [a,b]=t.numbers,h=t.numbers.at(-1);
    for(const x of all('[data-add]'))x.setAttribute('aria-pressed',x.dataset.add===change);
    $('view').innerHTML=receipt(t);
    $('key').textContent='Prices on the shorter walk to H. Each jump can knock off one point at most.';
    const spot=t.bad>0;
    outcome(spot||!t.anchored?'no':'yes',
      spot?'Caught you on the first jump.':!t.anchored?'Every jump passes. Look at H.':'All 1,425 jumps pass. H costs zero.',
      spot?'From '+fmt(a)+' to '+fmt(b)+' in one jump. That’s two points.':
      !t.anchored?'You changed the price at the finish as well. I didn’t agree to pay for standing still.':
      'How would you get a higher starting price past the first test?',
      'Start at '+fmt(a)+'. Subtract '+h+' at H. Difference '+fmt(a-h)+'.',
      'We test one route here. The proof checks all 213,418 pairs of numbered dots a jump apart.');
  }else{
    const k=Number($('start').value),r=race(road,k,goal);
    for(const b of all('[data-goal]'))b.setAttribute('aria-pressed',b.dataset.goal===goal);
    $('view').innerHTML=finish(road,goal);
    $('key').textContent='One shortest finish at '+goal+'. All the numbers refer to the old road.';
    const why=k===0?'We start on the second prime and leave out landing 116.':
      k===1?'Four starts tie. Each can get to 117 in one jump. Try moving the inner circle out by one.':
      'One quickest start. I can now pay for delivery straight to landing 117.';
    outcome('yes',fmt(r.steps)+' jumps to '+goal+'.',why,
      'Starting price '+fmt(r.start)+'. Final price '+r.end+'. Each jump can save at most one.',
      goal+' is at '+pair(r.destination)+', radius '+radius(r.destination)+'. '+
      (goal==='F'?'You’re across. Either of the other two primes is one jump away.':
       goal==='H'?'This is the farthest you can go.':'You can get to H in the same number of jumps.'));
  }
  resize();
}

function place(n){
  $('which').value=String(n);
  erased=false;
  show();
}
$('which').addEventListener('input',()=>place($('which').value));
$('back').addEventListener('click',()=>place(+ $('which').value-1));
$('ahead').addEventListener('click',()=>place(+ $('which').value+1));
for(const b of all('[data-place]'))b.addEventListener('click',()=>place(b.dataset.place));
for(const b of all('[data-mode]'))b.addEventListener('click',()=>{mode=b.dataset.mode;show();});
for(const b of all('[data-goal]'))b.addEventListener('click',()=>{goal=b.dataset.goal;show();});
for(const b of all('[data-add]'))b.addEventListener('click',()=>{change=b.dataset.add;show();});
$('start').addEventListener('change',show);
$('erase').addEventListener('click',()=>{erased=!erased;show();});
$('shave').addEventListener('click',()=>{removed=!removed;show();});

function resize(){
  if(parent!==window)parent.postMessage({type:'moat-runner-height',
    height:Math.ceil(document.querySelector('main').getBoundingClientRect().height)},'*');
}
if('ResizeObserver'in window)new ResizeObserver(resize).observe(document.querySelector('main'));
addEventListener('resize',resize);
addEventListener('load',resize);
for(const d of all('details'))d.addEventListener('toggle',resize);
show();
