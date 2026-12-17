'use strict';
const el=id=>document.getElementById(id);
let stage=0, R=47, focus=0, col=3;
const pairOfRings=new Map([47,48].map(r=>{
  const tiles=farms(35,r), inbox=mail(tiles), states=sweep(inbox);
  return [r,{tiles,states}];
}));
const markName=['Neither','Inner','Outer','Both'];
const cell=(v,m=0)=>`<span class="tag c${m}">${v}</span>`;
const bits=n=>n.toString(2).padStart(8,'0');
const hex=n=>n.toString(16).toUpperCase().padStart(2,'0');
function table(head,rows) {
  const th=head.map(h=>'<th scope="col">'+h+'</th>').join('');
  const body=rows.map(([h,...td])=>'<tr><th scope="row">'+h+'</th>'+td.map(x=>'<td>'+x+'</td>').join('')+'</tr>').join('');
  return '<table><thead><tr>'+th+'</tr></thead><tbody>'+body+'</tbody></table>';
}
function dump(bytes,other) {
  const row=k=>Array.from(bytes.slice(k,k+16),(v,n)=>v!==other[k+n]?
    '<span class="hot">'+hex(v)+'</span>':v?'<b>'+hex(v)+'</b>':'00').join(' ');
  const lines=Array.from({length:16},(_,i)=>(i*16).toString().padStart(3,' ')+'   '+row(16*i));
  return '<pre tabindex="0">'+lines.join('\n')+'</pre>';
}
function inspectLetters(pair,other) {
  const cards=pair.map(({i,j,letter},idx)=>'<div><h3>'+(idx?'Right':'Left')+' square ('+i+', '+j+')</h3>'+
    dump(letter,other[idx].letter)+'</div>');
  el('hex').innerHTML='<p>Offsets on the left are decimal, starting at zero. The first four bytes are list lengths. The lists themselves start at 4. The inner marks start at 196 and the outer marks at 212. Bit zero belongs to group one. Status is at 228. The last 27 bytes are padding.</p>'+
    '<p>Underlined in red is the only byte in each letter that changes when we move the outer circle.</p>'+
    '<div class="records">'+cards.join('')+'</div>';
}
function choose(key,want) {
  document.querySelectorAll('[data-'+key+']').forEach(b=>b.setAttribute('aria-pressed',String(Number(b.dataset[key])===want)));
}
function readPair(tiles) {
  const pair=selectedPair(tiles), [l,r]=pair.map(t=>decode(t.letter));
  const ports=pair[0].faces[3];
  const show=(val,cls)=>'<strong style="color:'+cls+'">'+val+'</strong>';
  if(stage===0) {
    const block=ports[focus-1];
    const h=block?'Port '+focus+' has '+block.length+' primes.':'Three ways of meeting';
    const list=block?'They are '+block.map(p=>'('+p.x+', '+p.y+')').join(', ')+'.':
      'For the moment you may land only in the green strip. How many groups do the ten primes form?';
    const rows=ports.map((ps,k)=>[show(k+1,portInk[k]),ps.length,'('+ps[0].x+', '+ps[0].y+')']);
    return '<h2>'+h+'</h2><p>'+list+'</p>'+table(['Port','Primes','First prime'],rows)+
      '<p>Go up the strip. On the same row, go left to right. Give a group its number when you see it for the first time. Both farmers do this on their own.</p>';
  }
  if(stage===1) {
    const rows=ports.map((ps,k)=>[show(k+1,portInk[k]),l.lists[3][k],cell(r.lists[2][k],k<2?3:0)]);
    return '<h2>Why the two 2s?</h2><p>The right farmer has land outside the strip. Follow the red path through (18, 35) and (18, 37).</p>'+
      table(['Port','Left farmer','Right farmer'],rows)+
      '<p>The first two ports both lead to <b>his group 2</b>. He has just told us how to connect two groups on the left, without telling us where a single prime is.</p>';
  }
  const lists=faceNames.map((n,k)=>[n,...[l,r].map(b=>b.lists[k].map(g=>cell(g,b.mark(g))).join(''))]);
  lists.push(['Byte 212',...pair.map(t=>'<span class="bits">'+bits(t.letter[212])+'</span>')]);
  return '<h2>One byte changes in each letter</h2>'+table(['Face','Left farmer','Right farmer'],lists)+
    '<p>'+cell('Inner',1)+' '+cell('Outer',2)+' The rings mark individual primes. The letters give the mark to the entire group.</p>'+
    (R===47?'<p>The left farmer sees (17, 42) in group 3. The right one sees it in group 2. He also sees (20, 41) in group 4. Hence the two masks, 4 and 2 + 8 = 10.</p>':
      '<p>The outer band now starts at 46. Both primes fall short. Check the other bytes. In these two letters every single one has stayed put.</p>');
}
function readColumn(states) {
  const s=states[col+1];
  const rows=[...s.right].reverse().map(([j,ids])=>[j,ids.map(k=>cell(k,s.marks[k-1])).join('')||'–']);
  const first=states.find(x=>x.yes)?.i;
  const total=[...s.right.values()].flat().length, n=s.marks.length;
  const msg=s.yes?'Across. We knew at column '+first+'.':col===6?'A moat. No columns left.':'No crossing seen so far.';
  const intro=`<p>${total} right ports. ${n} live ${n===1?'class':'classes'}. Number them afresh in order of first appearance from the bottom up.</p>`;
  const legend=[1,2,3,0].map(k=>cell(markName[k],k)).join(' ');
  const result='<p id="answer">'+msg+'</p>';
  const extra=col===4?'<p class="callout">Switch rings. The numbers and colours here stay exactly the same. Look at the answer below them.</p>':
    col===6?'<p>The last right edge is empty in both runs. If I keep only the list, what answer can I give you?</p>':
    col===3&&R===47?'<p class="callout">Class 2 has both marks. Please remember that for one more column.</p>':'';
  return intro+table(['Row','Classes at the right edge'],rows)+'<div class="sub">'+legend+'</div>'+extra+result;
}
let opened=new Set('AB');
function pickLetters(run) {
  const n=run.tiles.length, pile=opened.has('+');
  const {found,count}=lettersOnly(run,[...opened],pile);
  const others=n-4;
  document.querySelectorAll('[data-tile]').forEach(b=>{
    b.setAttribute('aria-pressed',String(opened.has(b.dataset.tile)));
    const t=run.tiles.find(t=>quadrant.get(t.i+','+t.j)===b.dataset.tile);
    const m=decode(t.letter).mark(b.dataset.tile==='D'?1:2);
    b.querySelector('small').textContent=['No band','Inner band','Outer band','Both bands'][m];
  });
  el('pile').textContent=(pile?'Close':'Open')+' the other '+others+' letters';
  el('mailCount').textContent=count+' of '+n+' letters open';
  const all=count===n;
  el('mailTitle').textContent=found?'Across.':all?'A moat.':'No crossing in hand.';
  const has=x=>opened.has(x);
  el('mailText').textContent=found ? (has('B')?
    'B can get to the inner band. A can get to the outer one. Match the first entries on their common side. You can put every other letter away.':
    'D passes its inner mark to C through their second port. C passes it to A through their first port. A has the outer mark.') :
    all?'This time we have read every letter. We may answer no.':
    !count?'Open two letters. See if you can make that enough.':
    R===48?'A has lost its outer mark. We have more letters to read before we may say no.':
    has('A')&&has('D')&&!has('C')?
    'Both farmers see the very same prime. But I have thrown the coordinates away. Which pair of sides can I match?':
    !has('A')&&count===n-1?'One letter to go. What could possibly be in it?':
    'So far I cannot put the two marks together. I am still missing letters.';
}
function render(){
  choose('step',stage); choose('port',focus); choose('radius',R);
  el('ports').hidden=stage!==0;
  el('radii').hidden=stage<2;
  el('move').hidden=stage!==3;
  el('bytes').hidden=stage!==2;
  el('work').hidden=stage===4;
  el('desk').hidden=stage!==4;
  if(stage===4) {
    el('ask').textContent='How many letters do I really need?';
    el('note').textContent='Open and close the four letters. Try getting across with two. Now close one of them and try every other letter.';
    el('next').textContent='Back to the strip';
    pickLetters(pairOfRings.get(R));
    return;
  }
  el('work').classList.toggle('run',stage===3);
  const {tiles,states}=pairOfRings.get(R);
  const other=pairOfRings.get(R===47?48:47);
  el('ask').textContent=['The two squares share columns 13 to 17.','Now let the impala leave the strip.', 'Move the outer circle by one unit.', tiles.length+' letters. The coordinates are gone.'][stage];
  el('map').innerHTML=stage===3?sweepMap(tiles,states[col+1],R):pairMap(tiles,stage,focus);
  el('panel').innerHTML=stage===3?readColumn(states):readPair(tiles);
  if(stage===2)inspectLetters(selectedPair(tiles),selectedPair(other.tiles));
  el('back').disabled=col===0; el('forth').disabled=col===6;
  el('col').textContent='Column '+col;
  el('note').textContent=[
    'A port is one group connected entirely inside the shared strip. Can we get from port 1 to port 2?',
    'The two numbers in a row need not agree. What matters is whose numbers we are comparing. Now ask which groups can get to a coloured band.',
    'These two farmers have had their say. Other letters change too. Let us give all the letters to somebody who has never seen a prime.',
    'The red dots are list entries. We no longer have their coordinates. Match entries by row and position, pass on the connections and remember if we have ever joined the two bands.'
  ][stage];
  el('next').textContent=['Let us out →','Read the letters →','Join the letters →','Pick your letters →'][stage];
}
function go(k){
  stage=k;focus=0;
  if(k<2)R=47;
  if(k===3)col=3;
  if(k===4){opened=new Set('AB');R=47;}
  render();
}
document.querySelectorAll('[data-step]').forEach(b=>b.onclick=()=>go(Number(b.dataset.step)));
document.querySelectorAll('[data-port]').forEach(b=>b.onclick=()=>{focus=Number(b.dataset.port);render();});
document.querySelectorAll('[data-radius]').forEach(b=>b.onclick=()=>{R=Number(b.dataset.radius);render();});
function toggleLetter(x) {
  if(opened.has(x))opened.delete(x);
  else opened.add(x);
  render();
}
document.querySelectorAll('[data-tile]').forEach(b=>b.onclick=()=>toggleLetter(b.dataset.tile));
document.querySelectorAll('[data-pick]').forEach(b=>b.onclick=()=>{opened=new Set(b.dataset.pick);render();});
el('pile').onclick=()=>toggleLetter('+');
el('next').onclick=()=>go((stage+1)%5);
el('back').onclick=()=>{col=Math.max(0,col-1);render();};
el('forth').onclick=()=>{col=Math.min(6,col+1);render();};
el('reset').onclick=()=>{col=0;render();};
render();
if(parent!==window && typeof ResizeObserver!=='undefined') new ResizeObserver(()=>parent.postMessage({
  type:'moat-letters-height',height:Math.ceil(document.body.getBoundingClientRect().height)
},'*')).observe(document.body);
