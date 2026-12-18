const el=id=>document.getElementById(id);
const {trips,r,j}=data.meeting;
const names=new Map([[r.join(','),'R'],[j.join(','),'J'],[data.letters.C.join(','),'C'],[data.letters.H.join(','),'H']]);
const name=p=>names.get(p.join(','))||'';
const label=p=>'('+p.join(', ').replaceAll('-','−')+')';
const ink='#163441',sea='#006857',grey='#90a5ab',red='#ac3419',gold='#895000',white='white';
const d=([x,y],[a,b])=>(x-a)**2+(y-b)**2;
const firstPlain=trips.findIndex(w=>w[14][0]===j[0]&&w[14][1]===j[1]);
let index=0,chosen=[];
const rows=[];
function showSheet(i) {
  index=(i+trips.length)%trips.length;
  el('range').value=String(index+1);
  draw();
}
el('prev').onclick=()=>showSheet(index-1);
el('next').onclick=()=>showSheet(index+1);
el('range').oninput=e=>showSheet(Number(e.target.value)-1);
el('clear').onclick=()=>{chosen=[];draw()};
function toggle(i) {
  if(chosen.includes(i))chosen=chosen.filter(j=>i!==j);
  else {if(chosen.length===2)chosen.shift();chosen.push(i)}
  draw();
}
for(let i=0;i<=21;i++) {
  const fixed=i===0||i===21, b=document.createElement(fixed?'div':'button');
  b.className='row'+(fixed?' fixed':'');
  if(!fixed){
    b.dataset.line=String(i);
    b.onclick=()=>toggle(i);
  }
  el('list').appendChild(b);
  rows.push(b);
}
const coord=([x,y])=>[224+9*x,371-9*(y-38)];
const text=([x,y],s,c=ink,z=16,a='middle')=>'<text x="'+x+'" y="'+y+
  '" text-anchor="'+a+'" font-size="'+z+'" font-weight="650" font-family="Arial,Helvetica,sans-serif" fill="'+c+'">'+s+'</text>';
const line=([x,y],[a,b],c,w,dash='')=>'<line x1="'+x+'" y1="'+y+'" x2="'+a+'" y2="'+b+
  '" stroke="'+c+'" stroke-width="'+w+'" stroke-linecap="round"'+(dash?' stroke-dasharray="'+dash+'"':'')+'/>';
const dot=([x,y],r,c)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'" stroke="white" stroke-width="1.6"/>';
function examine(w) {
  const path=w.map((p,i)=>[p,i]).filter(([,i])=>!chosen.includes(i));
  const errors=[],changes=[];
  for(let i=1;i<path.length;i++){
    const [a,u]=path[i-1],[b,v]=path[i],n=d(a,b);
    if(v!==u+1)changes.push([u,v,n]);
    if(n===0||n>36)errors.push([u,v,n]);
  }
  return {path,errors,changes};
}
function outAndBack(p,q) {
  const [x,y]=coord(p),[a,b]=coord(q),n=Math.hypot(a-x,b-y);
  const u=(a-x)/n,v=(b-y)/n,at=(f,s=0)=>[x+u*f-(4+s)*v,y+v*f+(4+s)*u];
  return line(at(9),at(n-12),ink,2.9)+'<polygon fill="'+ink+'" points="'+
    [at(n-11),at(n-20,4),at(n-20,-4)].map(p=>p.join(',')).join(' ')+'"/>';
}
function plot(w,{path,errors}) {
  let svg='<rect width="388" height="402" rx="8" fill="#f3f6f6"/>';
  svg+=line([26,33],[80,33],ink,2)+line([26,28],[26,38],ink,2)+line([80,28],[80,38],ink,2)+text([95,39],'6');
  for(let i=1;i<w.length;i++)svg+=line(coord(w[i-1]),coord(w[i]),grey,2,'3 4');
  for(let i=1;i<path.length;i++){
    const [a,u]=path[i-1],[b,v]=path[i],n=d(a,b),bad=n>36||n===0;
    if(!bad&&v===u+1&&((u===12&&!chosen.includes(14))||(u===13&&!chosen.includes(12)))&&
        d(w[12],w[14])===0) {
      svg+=outAndBack(a,b);
      continue;
    }
    const [x,y]=coord(a);
    if(n===0)svg+='<circle cx="'+x+'" cy="'+y+'" r="16" stroke="'+red+'" fill="none" stroke-width="3"/>';
    else svg+=line([x,y],coord(b),bad?red:v>u+1?sea:ink,v>u+1?5:3.4,bad?'6 5':'');
  }
  for(const [p,i] of path) {
    const [x,y]=coord(p), tag=name(p);
    const c=tag==='R'?gold:ink;
    svg+='<g><title>'+i+' · '+label(p)+'</title>'+dot([x,y],tag?10:i===0||i===21?8:5.8,c)+
      (tag?text([x,y+5],tag,white,14):'')+'</g>';
  }
  for(const i of chosen) {
    const [x,y]=coord(w[i]);
    // When a dot is visited twice it can survive a crossed-out line.
    if(path.some(([v])=>d(v,w[i])===0))continue;
    svg+=dot([x,y],8.3,'#b4452c')+line([x-3.2,y+3.2],[x+3.2,y-3.2],white,2.4)+
      line([x-3.2,y-3.2],[x+3.2,y+3.2],white,2.4);
  }
  svg+=text([232,377],'P5',ink,17,'start')+text([228,35],'P7',ink,17,'end');
  el('plot').innerHTML=svg;
  el('plot').setAttribute('aria-label',errors.length?'The proposed walk has an impossible jump.':
    'The '+(path.length-1)+' jumps from P5 to P7 go through '+path.map(([p])=>name(p)).filter(Boolean).join(', ')+'.');
}
function draw() {
  const w=trips[index], info=examine(w);
  const errors=info.errors;
  const numbers=[...chosen].sort((a,b)=>a-b);
  el('number').textContent='Sheet '+(index+1)+' of '+trips.length;
  el('clear').disabled=!chosen.length;
  for(const [i,b] of rows.entries()) {
    b.innerHTML='<b>'+i+'</b><span>'+label(w[i])+'</span><em>'+name(w[i])+'</em>';
    if(b.tagName==='BUTTON') {
      b.setAttribute('aria-pressed',String(chosen.includes(i)));
      b.setAttribute('aria-label','Cross out landing '+i+', '+name(w[i])+' '+label(w[i]));
    }
  }
  plot(w,info);
  const other=el('other');
  const loop=d(w[12],w[14])===0;
  let go=loop?firstPlain:0;
  other.textContent=loop?'Try a walk with no repeats':'Try a walk with a repeat';
  const more=2-chosen.length;
  const result=el('result'),note=el('note'),answer=el('answer');
  const wins=more?[]:trips.map(x=>examine(x).errors.length===0);
  const count=wins.filter(Boolean).length;
  result.textContent=(21-chosen.length)+' jumps';
  el('total').textContent=more?'':'Works on '+count+' of '+trips.length+' sheets';
  answer.dataset.ok=chosen.length?String(!errors.length):'';
  if(errors.length) {
    const [a,b,n]=errors[0];
    result.textContent='Check '+a+' → '+b;
    note.textContent=n===0?'Lines '+a+' and '+b+' land on the same prime. Every jump must go to a different prime.':
      'From '+label(w[a])+' to '+label(w[b])+' the squared distance is '+n+'. Our limit is 6 × 6 = 36.';
    note.textContent+=more?' You have one more line to cross out.':' Click either crossed line to put it back.';
  } else if(!chosen.length) {
    note.textContent=loop?'Which prime did I visit twice?':'No prime occurs twice. Can you still save two jumps?';
  } else if(more) {
    note.textContent='Still a legal walk. Which other line can you do without?';
  } else {
    result.textContent='19 jumps without lines '+numbers.join(' and ');
    const [a,b,n]=info.changes[0];
    note.textContent='Jump straight from line '+a+' to line '+b+'. The squared distance is '+n+'. ';
    if(count<trips.length){
      note.textContent+='It works here. Now try a sheet where it fails.';
      go=wins.indexOf(false);
      other.textContent='Show me a failure';
    }else{
      note.textContent+=loop?'You’ve saved a trip from C to R and back. Try the same trick on a walk with no repeats.':
        'C can get to H in one jump. You’ve saved two jumps on every sheet.';
    }
  }
  if(wins.length&&count&&errors.length){
    go=wins.indexOf(true);
    other.textContent='Show me where it works';
  }
  other.onclick=()=>showSheet(go);
}
showSheet(0);
if(parent!==window)new ResizeObserver(()=>parent.postMessage({
  type:'moat-pencil-height',height:Math.ceil(document.body.getBoundingClientRect().height)
},'*')).observe(document.body);
