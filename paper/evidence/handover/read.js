const byId=k=>document.getElementById(k);
const {choices,three,dots,cost,start,end}=survey();
const picker=byId('pick');
const lengthOf=k=>Number.isInteger(Math.sqrt(k))?String(Math.sqrt(k)):'√'+k;
const point=p=>'('+p[0]+', '+p[1]+')';
const ink='#172f40',blue='#285c9d',green='#06695e',rust='#813913';
let returning=false;
for(const [i,row] of choices.entries()){
  const option=document.createElement('option');
  option.value=i;
  option.textContent=(i+1)+' / 10 · '+point(row.p);
  picker.add(option);
}

const xy=([x,y])=>[80+(x-8593)*25,390-(y-8656)*25];
function plot(row,caption){
  const {walk,changes}=row;
  const route=byId('route');
  const circle=([x,y],r,fill,rest='')=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+fill+'" '+rest+'/>';
  const text=(x,y,t,c,n=25)=>'<text x="'+x+'" y="'+y+'" text-anchor="middle" font-size="'+n+'" fill="'+c+'">'+t+'</text>';
  let s='<svg viewBox="0 0 660 447" role="img" aria-labelledby="picTitle picDesc">'+
    '<title id="picTitle">A walk from u to w</title><desc id="picDesc">'+caption+' The list of jumps is below.</desc>';
  for(const [i,place,c,shade] of [[0,'You',blue,'#e9f1fa'],[1,'Both',rust,'#fff5db'],[2,'Me',green,'#e2f4ef']]){
    const x=67.5+i*175;
    s+='<rect x="'+x+'" y="52.5" width="175" height="350" fill="'+shade+'"/>'+text(x+87.5,36,place,c,28);
  }
  for(let x=8593;x<=8613;x++)for(let y=8656;y<=8669;y++)s+=circle(xy([x,y]),1.5,'#b1c8d3');
  for(const x of [8593,8600,8606,8613])s+=text(xy([x,0])[0],434,x,ink,23);
  for(const y of [8656,8669])s+=text(33,xy([0,y])[1]+7,y,ink,23);
  // One choice doubles back on a common edge. Draw both directions.
  for(let i=1;i<walk.length;i++){
    const a=walk[i-1],b=walk[i],p=xy(a),q=xy(b);
    const over=cost(a,b)>10;
    const colour=changes.filter(j=>j<i).length%2?green:blue;
    const d=Math.hypot(q[0]-p[0],q[1]-p[1]);
    const dx=(q[0]-p[0])/d,dy=(q[1]-p[1])/d;
    const offset=walk.some((v,k)=>v===b&&walk[k+1]===a)?5:0;
    const coord=(u,v=0)=>[p[0]+u*dx-(v+offset)*dy,p[1]+u*dy+(v+offset)*dx];
    s+='<path data-jump="'+i+'" d="M '+coord(0)+' L '+coord(d)+'" stroke="'+colour+'" '+
       'stroke-width="5" stroke-linecap="round" '+(over?'stroke-dasharray="9 9"':'')+'/>';
    if(d>45)s+='<path d="M '+coord(d/2+7)+' L '+coord(d/2-5,7)+' '+coord(d/2-5,-7)+'Z" fill="'+colour+'"/>';
  }
  s+=text(205,391,'u',blue,29)+text(482,120,'w',green,29);
  const at=changes.map(i=>walk[i]);
  for(const p of dots){
    const centre=xy(p),idx=choices.findIndex(r=>r.p===p);
    if(idx>=0&&!returning)s+='<g data-dot="'+idx+'"><title>'+point(p)+'</title>'+
      circle(centre,13,'transparent','class="guide" stroke="#aa7632" stroke-width="1.8"');
    if(at.includes(p)){
      s+=circle(centre,16,'#ffe5a3','stroke="'+rust+'" stroke-width="2.6"');
      s+=text(centre[0],centre[1]+8.5,choices[idx].port,rust);
    }else if(row===choices[0]&&three.changes.some(i=>three.walk[i]===p)){
      s+=circle(centre,15,'white','stroke="'+rust+'" stroke-width="1.9"');
      s+=text(centre[0],centre[1]+8.5,choices[idx].port,rust);
    }else s+=circle(centre,p===start||p===end?10:7.6,ink,'stroke="white" stroke-width="2"');
    if(idx>=0&&!returning)s+=circle(centre,14,'transparent')+'</g>';
  }
  route.innerHTML=s+'</svg>';
}
function show(){
  const n=picker.selectedIndex;
  const row=returning?three:choices[n];
  const {K,walk,changes}=row;
  byId('once').setAttribute('aria-pressed',String(!returning));
  byId('again').setAttribute('aria-pressed',String(returning));
  byId('picker').hidden=returning;
  byId('method').hidden=!returning;
  byId('prev').disabled=n===0;
  byId('next').disabled=n===choices.length-1;
  const price=[0,0];
  const list=byId('steps');
  list.replaceChildren();
  for(let i=1;i<walk.length;i++){
    const who=changes.filter(j=>j<i).length%2;
    const d=cost(walk[i-1],walk[i]);
    const li=document.createElement('li');
    li.className=who?'b':'a';
    li.textContent=(who?'Me':'You')+' · '+point(walk[i])+' · '+lengthOf(d)+
      (changes.includes(i)?' · Pass the pencil':'');
    list.append(li);
    price[who]=Math.max(price[who],d);
  }
  byId('mine').textContent=lengthOf(price[0]);
  byId('yours').textContent=lengthOf(price[1]);
  byId('price').textContent=lengthOf(K);
  byId('price').classList.toggle('ok',returning);
  const words=returning?'Eleven jumps. I return the pencil at 2. You go the long way round and give it back to me at 3. I have just one jump left.':
    n<3?(n===0?'We meet at 1. I can get to 2. The broken jump from 2 to 3 costs four. Try a different meeting place or ask me for the pencil back.':'We meet in port 1. I still need the broken jump of four. Try any other ring, or ask me for the pencil back.'):
    n===3?'Meet in port 2. You need √26. I need 4. Look at the two arrows on the same line. I take your last jump in reverse.':
    n<6?'Meet in port 2. You need √26 just to get to me. I still need the jump of four to get to w.':
    'Meet in port 3. I can finish with √10. Have a look at the broken blue jumps you would have to make.';
  byId('comment').textContent=words;
  plot(row,words);
  resize();
}
function selectDot(n){
  if(returning||n<0||n>=choices.length)return;
  picker.selectedIndex=n;
  show();
}
picker.addEventListener('change',show);
byId('prev').onclick=()=>selectDot(picker.selectedIndex-1);
byId('next').onclick=()=>selectDot(picker.selectedIndex+1);
byId('once').onclick=()=>{returning=false;show()};
byId('again').onclick=()=>{returning=true;show()};
byId('route').onclick=e=>{
  const item=e.target.closest('[data-dot]');
  if(item)selectDot(Number(item.dataset.dot));
};
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-handover-height',
    height:document.querySelector('main').getBoundingClientRect().height},'*');
}
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
addEventListener('resize',resize);
addEventListener('load',resize);
for(const item of document.querySelectorAll('details'))item.addEventListener('toggle',resize);
show();
