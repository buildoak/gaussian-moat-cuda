const {get}=experiment(data);
const $=id=>document.getElementById(id);
const examples=[...document.querySelectorAll('nav button')];
const limit=77568, firstMeetings=[22,23,33,34];
const oldColor='#25558e',newColor='#00665c',joint='#a33d19',ink='#172f40';
let n,walk;
const xy=([x,t])=>[38+4*(x-426),551-4*(t-405)];
const pair=([x,y])=>'('+x+', '+y+')';
const full=([x,y])=>'('+x+', '+(60010000+y)+')';
const num=x=>x.toLocaleString('en-US');
const [A,D,B,Z]=[data.old[0][0],data.now[30][0],data.old.at(-1)[0],data.old[15][0]];
function diagram(k){
  const {old,now,j}=walk;
  const ring=old[k];
  const choices=data.now[k+8];
  const dot=(p,r,color,outline='white',width=1)=>{
    const [x,y]=xy(p);
    return `<circle cx="${x}" cy="${y}" r="${r}" stroke="${outline}" stroke-width="${width}" fill="${color}"/>`;
  };
  let s=`<svg viewBox="0 0 368 586" role="img" aria-labelledby="caption"><title id="caption">Walk ${n} meets the new road after ${j} jumps. Blue dot at ${pair(ring)}. Green choices ${choices.map(pair).join(', ')}.</title><g stroke-linecap="round" stroke-linejoin="round">`;
  const text=(x,y,word,c=ink)=>`<text x="${x}" y="${y}" text-anchor="middle" fill="${c}" font-size="21" font-weight="650" stroke="white" stroke-width="4" paint-order="stroke">${word}</text>`;
  for(const y of [405,428,451,478,505,533]){
    const v=xy([0,y])[1];
    s+=`<path d="M 5 ${v} H 363" fill="none" stroke="#cedee4" stroke-width="1" stroke-dasharray="3 6"/>`;
  }
  for(const p of [...data.old.flat(),...data.now.flat()])s+=dot(p,2.4,'#b2c6ce','none');
  const line=(points,c,dash='')=>{
    const route=points.map(xy).join(' L');
    s+=`<path d="M${route}" fill="none" stroke="${c}" stroke-width="2.9" ${dash}/>`;
    for(const p of points)s+=dot(p,3.45,c);
  };
  line(old.slice(0,j+1),oldColor);
  line(now.slice(0,j+9),newColor,'stroke-dasharray="5 4"');
  line(old.slice(j),joint);
  for(const [p,label,dx,dy,c] of [[A,'A',21,20,ink],[B,'B',-25,-3,ink],[Z,'Z',21,3,oldColor],[D,'D',24,-6,j===22?joint:ink]]){
    const [x,y]=xy(p);
    if(p!==D||j===22)s+=dot(p,5.5,c);
    else s+=dot(p,4,'white',ink,1.5);
    s+=text(x+dx,y+dy,label,c);
  }
  // Multiple choices can be as little as sqrt(2) apart. Keep their centres visible.
  for(const p of choices){
    const [x,y]=xy(p);
    s+=`<rect x="${x-5}" y="${y-5}" width="10" height="10" fill="none" stroke="white" stroke-width="4.5"/><rect x="${x-5}" y="${y-5}" width="10" height="10" fill="none" stroke="${newColor}" stroke-width="2.25"/>`;
  }
  s+=dot(ring,10,'none','white',5)+dot(ring,10,'none',oldColor,2.8);
  $('map').innerHTML=s+'</g></svg>';
}
function chooseStep(k){
  const {old,j,options}=walk;
  $('step').value=k;
  $('which').textContent='After '+k+' old jumps and '+(k+8)+' new';
  const yes=options.includes(k),name=String(old[k])===String(D)?'D':k===34?'B':k===15?'Z':k===0?'A':'';
  const place=(name?name+' ':'')+full(old[k]);
  const title=yes?(k===j?'First meeting. ':'Yes, but we could meet earlier. '):'Too soon. ';
  const count=data.now[k+8].length;
  const body=yes?'Both walks can be at '+place+'.':
    'You are at '+place+'. '+(count===1?'The only green landing is '+full(data.now[k+8][0])+'.':'None of the '+count+' green landings is here.');
  $('answer').innerHTML='<b class="'+(yes?'red':'blue')+'">'+title+'</b>'+body;
  $('earliest').textContent=k===j?'Try one jump earlier':'Take me to the first meeting';
  diagram(k);
  resize();
}
function select(i){
  if(!Number.isInteger(i)||i<1||i>limit){
    $('issue').textContent='Give me a whole number from 1 to 77,568.';
    $('issue').hidden=false;
    $('pick').setAttribute('aria-invalid','true');
    $('pick').focus();
    return;
  }
  $('issue').hidden=true;
  $('pick').removeAttribute('aria-invalid');
  n=i;
  walk=get(n);
  const {old,now,j}=walk;
  const kept=34-j;
  $('pick').value=n;
  $('prev').disabled=n===1;
  $('next').disabled=n===limit;
  examples.forEach((button,b)=>button.setAttribute('aria-pressed',String(firstMeetings[b]===j)));
  $('score').innerHTML='<b>'+(kept===0?'Meet at B':kept===1?'Keep the last jump':'Keep the last '+kept+' jumps')+'</b>Walk '+num(n)+'. Replace '+j+' jumps with '+(j+8)+'. '+(kept===0?'We have to redo the entire middle.':'Meet at '+(j===22?'D ':'')+full(old[j])+'.');
  let rows='';
  for(let k=0;k<now.length;k++){
    const prev=k<8?'<td>–</td><td>–</td>':'<td>'+(k-8)+'</td><td>'+pair(old[k-8])+'</td>';
    rows+='<tr'+(k>=j+8?' class="saved"':'')+'>'+prev+'<td>'+k+'</td><td>'+pair(now[k])+'</td></tr>';
  }
  $('rows').innerHTML=rows;
  chooseStep(j);
}
function read(){
  const v=$('pick').value.trim();
  select(/^(?:\d+|\d{1,2},\d{3})$/.test(v)?Number(v.replace(',','')):NaN);
}
$('prev').onclick=()=>select(n-1);
$('next').onclick=()=>select(n+1);
$('jump').onclick=read;
$('pick').onkeydown=e=>{if(e.key==='Enter')read()};
$('surprise').onclick=()=>select(1+Math.floor(Math.random()*limit));
$('step').oninput=()=>chooseStep(Number($('step').value));
$('earliest').onclick=()=>chooseStep(Number($('step').value)===walk.j?walk.j-1:walk.j);
examples.forEach((button,b)=>button.onclick=()=>select(data.examples[b]));
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-reunion-height',
    height:document.querySelector('main').getBoundingClientRect().height},'*');
}
if('ResizeObserver' in window)new ResizeObserver(resize).observe(document.querySelector('main'));
addEventListener('resize',resize);
addEventListener('load',resize);
for(const item of document.querySelectorAll('details'))item.addEventListener('toggle',resize);
select(data.sample);
