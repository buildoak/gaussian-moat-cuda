function experiment(document,letters,pair) {
  const by=id=>document.getElementById(id);
  const put=(id,str)=>{by(id).textContent=str;};
  const fmt=x=>x.toLocaleString('en-US');
  const pick=(ids,f)=>ids.forEach(id=>by(id).addEventListener('click',()=>f(id)));
  const pressed=(ids,item)=>ids.forEach(id=>by(id).setAttribute('aria-pressed',String(id===item)));
  const modes=['all','middle','split','one'];
  function compare(mode) {
    const cross=readAll(letters,mode);
    pressed(modes,mode);
    by('lists').dataset.mode=mode;
    const hidden=mode==='middle'||mode==='split';
    for(const name of ['linkLine','linkWord','lost'])
      by(name).setAttribute('display',name==='lost'?(hidden?'inline':'none'):(hidden?'none':'inline'));
    by('answer').dataset.yes=String(cross);
    put('result',cross?'The collector can see a crossing.':'The collector has lost the crossing.');
    put('explanation',{
      all:'Read the first positions from the bottom upwards. The two 1s in tile (4,9) belong to the same group. The farmer in the middle can take us from (20,47) to (20,49).',
      middle:'We have split the faces of (4,9). The impala can still make the very same jump. The farmer to the left, (3,9), saw it too. Try the second port in that column.',
      split:'Each face still knows everything about its own ports. We have forgotten that the two 1s in tile (4,9) name the same group. The jump is legal. Which of the letters can tell us that now?',
      one:'Keep all the other omissions. Join just the first positions of the two lists in tile (4,9). This one piece of information is enough.'
    }[mode]);
    return cross;
  }
  pick(modes,compare);
  let tile='T',p=5;
  function open() {
    pressed(['T','U'],tile);
    const {hex,raw}=pair[tile],rows=readNames(16,BigInt('0x'+hex));
    put('number',hex.match(/../g).join(' ').toUpperCase());
    put('decimal',fmt(rows[0].start));
    put('place',p);
    by('back').disabled=p===1;
    by('next').disabled=p===16;
    by('position').value=String(p);
    const {start,x,unit,fresh,k,b}=rows[p-1];
    let at=rows.findIndex(r=>r.x===x)+1;
    for(let i=1;i<=16;i++) {
      put('g'+i,raw[i-1]);
      put('x'+i,i<=p?rows[i-1].x:'·');
      by('p'+i).dataset.state=i===p?'now':i<p&&rows[i-1].x===x?'repeat':'';
    }
    put('reading',fresh?'New group. Give it the next name, '+x+'.':
      'Group '+raw[p-1]+' first occurred at port '+at+'. Use '+x+' again.');
    put('working','Of the '+b+' old names, skip '+x+'. Each accounts for '+fmt(unit)+' possible '+(unit===1n?'ending':'endings')+'.');
    put('formula',fmt(start)+' − '+x+' × '+fmt(unit)+' = '+fmt(k));
    put('end',p===16?'There is no remainder. All sixteen ports have their names.':
      'Use the remainder to read port '+(p+1)+'.');
    return rows;
  }
  pick(['T','U'],name=>{tile=name;open();});
  function move(i) {
    p=Math.min(16,Math.max(1,i));return open();
  }
  pick(['back','next','finish','join'],id=>move({back:p-1,next:p+1,finish:16,join:7}[id]));
  by('position').addEventListener('input',e=>move(Number(e.target.value)));
  const presets=['n2','n16','n192'];
  function count(n) {
    const m=M(n), bits=(m-1n).toString(2).length;
    by('contacts').value=String(n);
    pressed(presets,'n'+n);
    put('howmany',fmt(n)+(n===1?' contact':' contacts'));
    put('m',fmt(m));
    put('bits',bits+' '+(bits===1?'bit':'bits')+'  ·  '+Math.ceil(bits/8)+' whole '+(bits<=8?'byte':'bytes'));
    return bits;
  }
  pick(presets,id=>count(Number(id.slice(1))));
  by('contacts').addEventListener('input',e=>count(Number(e.target.value)));
  compare('all');open();count(16);
  return {compare,move,count,letters,pair};
}
