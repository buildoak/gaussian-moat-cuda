// We choose the order of delivery. The collector has to start at column zero.
// A job is represented here by its address and the 256 bytes of its letter.
function piles(R) {
  const boxes=[];
  for(const job of mail(farms(35,R))) (boxes[job.i]??=[]).push(job);
  return boxes;
}
function desk(boxes, sequence) {
  const onDesk=new Set(), seen=new Set(), steps=[];
  let f={i:-1,right:new Map(),marks:[],yes:false};
  let delivered=0, waiting=0, peak=0, frontier=0, verdict=null;
  for(const i of sequence) {
    if(!Number.isInteger(i) || !boxes[i] || seen.has(i)) throw Error('bad delivery');
    seen.add(i);
    onDesk.add(i);
    delivered+=boxes[i].length;
    waiting+=boxes[i].length;
    const before=waiting, start=f.i+1;
    peak=Math.max(peak,before);
    while(onDesk.delete(f.i+1)) {
      const box=boxes[f.i+1];
      f=openColumn(f,box);
      waiting-=box.length;
      frontier=Math.max(frontier,f.marks.length);
      if(!verdict && (f.yes || f.i===boxes.length-1))
        verdict={crossing:f.yes, after:delivered, trigger:i, column:f.i};
    }
    steps.push({i,delivered,before,waiting,start,end:f.i,live:f.marks.length,yes:f.yes});
  }
  return {steps,seen,onDesk,through:f.i,delivered,peak,frontier,waiting,verdict};
}

function postOffice(doc) {
  const $=key=>doc.getElementById(key);
  const put=(key,s)=>{$(key).textContent=String(s);};
  const buttons=[...doc.querySelectorAll('[data-column]')];
  const all=new Map([[47,piles(47)],[48,piles(48)]]);
  let radius=47, seq=[1,0,3];
  function show() {
    const boxes=all.get(radius);
    const d=desk(boxes,seq);
    const last=d.steps.at(-1), v=d.verdict;
    const total=boxes.reduce((n,x)=>n+x.length,0);
    for(const [k,i] of [['r47',47],['r48',48]]) $(k).setAttribute('aria-pressed',String(radius===i));
    buttons.forEach((b,i)=>{
      const state=d.onDesk.has(i)?'Waiting':d.seen.has(i)?'Read':'Send';
      b.dataset.state=state;
      b.disabled=d.seen.has(i);
      b.setAttribute('aria-label',state+' column '+i+', '+boxes[i].length+' letters');
      put('action'+i,state);
      put('size'+i,boxes[i].length+' letters');
    });
    $('undo').disabled=!seq.length;
    put('total',d.delivered+' of '+total);
    put('unread',d.waiting);
    put('peak',d.peak);
    put('live',last?.live??0);
    put('verdict',v?((v.crossing?'Yes':'No')+' after '+v.after+' letters'):'Still open');
    $('verdict').dataset.known=String(!!v);
    const event=v?'Column '+v.trigger+' let us finish reading column '+v.column+'. ':'';
    let note='';
    if(!last) note='Send any column. The collector must read column 0 first.';
    else if(last.end<last.start) note='Column '+last.i+' has arrived. We are waiting for column '+last.start+'.';
    else {
      const part=last.start===last.end?'column '+last.end:'columns '+last.start+' through '+last.end;
      note='We had '+last.before+' letters on the desk. We read '+part+'.';
    }
    if(!v && d.onDesk.has(3) && d.through===1) note='Column 3 is on the desk. Can we read it before we have read column 2?';
    if(v?.crossing && v.after===28 && d.peak===16) note+=' You have done it. We needed all 28 deliveries and room for just 16 letters.';
    put('report',note);
    put('decision',event+(v?(v.crossing?'The two marks have met.':'Every column has been read. The two marks never met.'):'We need more letters to decide.'));
    put('task',radius===47?'Can you make the collector wait for all 28 letters and never have more than 16 on the desk?':
        'We have moved the outer circle out by one unit. Can we now answer before reading all 30 letters?');
    $('history').innerHTML=d.steps.map(s=>{
      const decided=v && v.trigger===s.i;
      const reading=s.end<s.start?'Wait':s.start===s.end?String(s.end):s.start+'–'+s.end;
      return '<tr'+(decided?' class="key"':'')+'><th scope="row">'+s.i+(decided?' *':'')+
        '</th><td>'+s.delivered+'</td><td><span class="track"><span class="bar" style="width:'+(s.before*100/total)+'%"></span></span><b>'+
        s.before+'</b></td><td>'+reading+'</td><td>'+s.waiting+'</td><td>'+s.live+'</td></tr>';
    }).join('');
    $('receipt').hidden=!last;
    $('note').hidden=!v;
    return d;
  }
  function send(i) { if(!seq.includes(i)) seq.push(i); show(); }
  buttons.forEach((b,i)=>b.addEventListener('click',()=>send(i)));
  for(const [key,order] of [['start',[]],['pairs',[1,0,3,2,5,4,6]],['straight',[0,1,2,3,4,5,6]],['reverse',[6,5,4,3,2,1,0]]])
    $(key).addEventListener('click',()=>{seq=order.slice();show();});
  $('undo').addEventListener('click',()=>{seq.pop();show();});
  for(const r of all.keys()) $('r'+r).addEventListener('click',()=>{radius=r;show();});
  show();
  return show;
}
