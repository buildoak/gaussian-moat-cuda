const id=x=>document.getElementById(x);
const buttons=[...document.querySelectorAll('#limits button')];
const num=x=>x.toLocaleString('en-US');
const coord=p=>'('+p[0]+', '+p[1]+')';
const eq=(p,q)=>p[0]===q[0]&&p[1]===q[1];
const stones=board.filter(t=>t.a<=36&&t.b<=36);
const centre=stones.find(t=>eq(t.p,M));
const goal=board.find(t=>eq(t.p,U));
const included=()=>board.filter(t=>t.at<=k);
let many=false, k=36, chosen=centre, reveal=false;
const list=()=>many?included():stones;

function view(){
  const cells=list(), selected=chosen.p;
  const step=many?22:42;
  const xy=([x,y])=>many?[210+(x-1471)*step,210-(y-66900091)*step]
                        :[210+(x-1476)*step,210-(y-66900093)*step];
  const a=xy(U), b=xy(V), h=xy(selected);
  const line=([x,y],[u,v],c,w,d='')=>'<line x1="'+x+'" x2="'+u+'" y1="'+y+'" y2="'+v+
      '" stroke="'+c+'" stroke-width="'+w+'" stroke-dasharray="'+d+'"/>';
  const dot=([x,y],r,c,border='none',w=2)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+
      '" fill="'+c+'" stroke="'+border+'" stroke-width="'+w+'"/>';
  const label=([x,y],name,colour)=>'<text x="'+x+'" y="'+y+
      '" fill="'+colour+'" font-size="20" font-weight="650" text-anchor="middle"'+
      ' paint-order="stroke" stroke="white" stroke-width="4">'+name+'</text>';
  const tile=([x,y],fill,size)=>'<rect x="'+(x-size/2)+'" y="'+(y-size/2)+
      '" width="'+size+'" height="'+size+'" rx="2.5" fill="'+fill+'"/>';
  const blue='#235a97', green='#067565', red='#b43a13', ink='#183849';
  let layer='',hits='';
  cells.forEach(({p,d,at},i)=>{
    const pixel=xy(p);
    const fill=eq(p,selected)?'#f9d394':many&&at===40?'#fce4d8':'#e3edf1';
    layer+=tile(pixel,fill,step-1);
    if(!many||d>1){
      if(!many&&reveal){
        const [x,y]=pixel;
        layer+=line([x-5,y-5],[x+5,y+5],red,2.2)+line([x-5,y+5],[x+5,y-5],red,2.2);
      }else layer+=dot(pixel,many?2.75:4,'#577c8a');
    }
    hits+='<g data-i="'+i+'"><title>'+coord(p)+'</title>'+tile(pixel,'transparent',step)+'</g>';
  });
  if(many){
    for(let i=0;i<group.length;i++)for(const p of group.slice(i+1))
      layer+=line(xy(group[i]),xy(p),green,3);
    for(const p of group)layer+=dot(xy(p),7.5,green,'white',1.6);
    if(k===40)layer+=line(a,b,'white',7)+line(a,b,red,3.5);
    if(chosen.at>0&&chosen.d>1){
      const witness=group.find(([x,y])=>(x-selected[0])**2+(y-selected[1])**2===chosen.at);
      layer+=line(xy(witness),h,ink,2,'4 4');
    }
    layer+=dot(a,8,k===40?blue:'white',blue);
    layer+=label([a[0],a[1]-16],'U',blue);
  }else{
    layer+=line(a,b,'white',7)+line(a,b,red,3.5);
    layer+=line(a,h,ink,3,'7 5')+line(h,b,ink,3,'7 5');
    layer+=dot(a,9,blue,'white',2)+label([a[0]+32,a[1]+7],'U',blue);
    layer+=label([b[0]-32,b[1]+7],'V',green);
  }
  layer+=dot(b,many?11.5:9,green,'white',1.6);
  if(many)layer+='<text x="'+b[0]+'" y="'+(b[1]+6)+
    '" fill="white" font-size="16" font-weight="700" text-anchor="middle">V</text>';
  layer+=dot(h,many?(eq(selected,V)?13:10):15,'none',ink,many?2.4:3);
  if(!many)layer+=dot(h,5.5,red,'white',1.5);
  id('board').innerHTML=layer+hits;
  id('board').setAttribute('aria-label',(many?'Four primes and the '+cells.length+
    ' sites within the jump limit.':'41 possible middle squares between U and V.')+
    ' Selected '+coord(selected)+'. You can use the list below.');
}

function update(){
  const points=list(), i=points.indexOf(chosen);
  const {p,d,n,at,a,b}=chosen;
  id('split').setAttribute('aria-pressed',String(!many));
  id('many').setAttribute('aria-pressed',String(many));
  id('budget').hidden=!many;
  buttons.forEach(el=>el.setAttribute('aria-pressed',String(+el.textContent===k)));
  id('title').textContent=many?'How do you get in?':'Where do we land first?';
  id('ask').textContent=many?
    'Now you may go anywhere in the plane. You have to get to one of the four green primes. Which prime can you come from?':
    'Every shaded square is within six of both U and V. Touch any one. Or use the list.';
  id('key').textContent=many?
    (k===40?'The eight new squares are orange. U can get to V.':
     'Every landing within reach of the four, including the four. U is still too far.') :
    'The dashed route is your proposal. The red jump is too long.';
  if(id('pick').options.length!==points.length){
    id('pick').replaceChildren(...points.map(({p},j)=>{
      const el=document.createElement('option');
      el.value=j;
      el.textContent=(j+1)+' / '+points.length+'   '+coord(p);
      return el;
    }));
  }
  id('pick').value=String(i);
  id('mine').textContent=many?'Try V':'Try M';
  id('rule').textContent=many?(at?'Squared distance to the nearest green prime is '+at+'.':
    'One of the four green primes.'):'Squared jump lengths of '+a+' and '+b+'. Both fit.';
  const good=d===1;
  id('verdict').dataset.yes=String(good);
  id('verdict').textContent=good?(at?'U is prime. We are in.':'Prime. We are already inside.') :
    'Composite. You can’t land here.';
  id('product').textContent=good?'Norm '+num(n):num(n)+' = '+num(d)+' × '+num(n/d);
  id('explain').textContent=eq(p,M)?
    'Of all the squares we tested this one held out the longest. Try finding a divisor smaller than '+num(d)+'.':
    good?(at?'From U go six to the left and two down.': 'Each of the four can reach the other three in one jump.'):
    'Square the two coordinates and add. The number has a proper divisor.';
  id('check').textContent=many?(k===40?'Go back to six':'Allow √40'):(reveal?'Clear the crosses':'Try all 41');
  const primeCount=points.filter(t=>t.d===1).length;
  id('summary').innerHTML=many?'<strong>'+points.length+' sites. '+primeCount+' primes.</strong> '+
    (k===40?'Only U can get in and only at V. All the other 198 norms are composite.':
     'All the primes are on the inside. However many jumps you make, you can’t get here from U.'):
    reveal?'<strong>All 41 fail.</strong> How many squares would we need to check if I gave you an unlimited number of jumps?':'';
  view();
  resize();
}
function change(m,knew){
  many=m;k=knew;
  chosen=many?(k===40?goal:centre):centre;
  reveal=false;
  update();
}
function select(i){
  const points=list();
  chosen=points[(i+points.length)%points.length];
  update();
}
id('board').addEventListener('click',event=>{
  const node=event.target.closest('[data-i]');
  if(node)select(+node.dataset.i);
});
id('pick').onchange=()=>select(+id('pick').value);
id('back').onclick=()=>select(list().indexOf(chosen)-1);
id('next').onclick=()=>select(list().indexOf(chosen)+1);
id('split').onclick=()=>change(false,36);
id('many').onclick=()=>change(true,36);
buttons.forEach(el=>el.onclick=()=>change(true,+el.textContent));
id('mine').onclick=()=>select(list().findIndex(t=>eq(t.p,many?V:M)));
id('check').onclick=()=>{
  if(many)change(true,k===40?36:40);
  else{reveal=!reveal;update();}
};
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-split-height',
    height:Math.ceil(document.querySelector('main').getBoundingClientRect().height)},'*');
}
if('ResizeObserver'in window)new ResizeObserver(resize).observe(document.querySelector('main'));
addEventListener('resize',resize);
addEventListener('load',resize);
document.querySelector('details').addEventListener('toggle',resize);
update();
