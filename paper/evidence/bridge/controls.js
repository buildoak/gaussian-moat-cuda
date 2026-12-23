// The two drawings are made from the same lists as the distance calculation.
function experiment(doc, source) {
  const el = id => doc.getElementById(id);
  const put = (id,text) => { el(id).textContent = text; };
  const click = (id,fn) => el(id).addEventListener('click',fn);
  const attr = (id,k,v) => el(id).setAttribute(k,String(v));
  const ink='#172f40', grey='#7a929e', light='#c1cdd4', teal='#006e61', orange='#b13805', blue='#204e9c';
  const choices=['one','two','three'], colours=[teal,orange,blue];
  const words = i=>String(i).replace('-','−');
  const coord = p=>'('+p.map(words).join(', ')+')';
  const edgeName = ([p,q])=>coord(p)+' → '+coord(q);
  const plural = (n,s) => n+' '+s+(n===1?'':'s');
  const M=[0,59];
  let chart;
  try {
    chart=graph(source);
    ensure(chart.absent.get(key(M))===5,'Missing midpoint');
    put('status','Checked here using integer arithmetic. 97 Gaussian primes, 2,609 excluded sites and 578 primality certificates, including those for smaller factors.');
  } catch(err) {
    put('status','The landing data failed verification. '+err.message+'.');
    el('status').className='alert';
    throw err;
  }
  const {sites,tables}=chart;
  const labels = ['Figure 17','Skip A','Visit R'];
  const pairs = ['5 to 7','5 to R','R to 7'];
  const mark = p=>key(p)===key(P)?'5':key(p)===key(Q)?'7':'R';
  let proving=false, which=0, at=11;

  function board(x0,y0,scale) {
    const x=p=>Math.round(100*(240+scale*(p[0]-x0)))/100;
    const y=p=>Math.round(100*(240-scale*(p[1]-y0)))/100;
    let body='';
    const rect=(a,b,w,h,c)=>{body+='<rect x="'+a+'" y="'+b+'" width="'+w+'" height="'+h+'" fill="'+c+'"/>';};
    const join=(a,b,c,w=2,dash='')=>{
      body+='<path d="M'+x(a)+','+y(a)+' L'+x(b)+','+y(b)+'" fill="none" stroke="'+c+'" stroke-linecap="round" stroke-width="'+w+'"'+(dash?' stroke-dasharray="'+dash+'"':'')+'/>';
    };
    const dot=(p,c,r=4,fill='white',w=2)=>{
      body+='<circle cx="'+x(p)+'" cy="'+y(p)+'" r="'+r+'" stroke="'+c+'" stroke-width="'+w+'" fill="'+fill+'"/>';
    };
    const label=(p,text,dx,dy,c=ink)=>{
      body+='<circle cx="'+(x(p)+dx)+'" cy="'+(y(p)+dy-6)+'" r="9.5" fill="white"/>';
      body+='<text x="'+(x(p)+dx)+'" y="'+(y(p)+dy)+'" font-family="Arial, Helvetica, sans-serif" font-size="17" font-weight="700" text-anchor="middle" fill="'+c+'">'+text+'</text>';
    };
    function draw(alt) {
      attr('chart','aria-label',alt);
      el('chart').innerHTML=body;
    }
    return {x,y,rect,join,dot,label,draw};
  }

  function walkView() {
    const path=paths[which], n=path.length-1, end=n-6;
    const c=colours[which], b=board(-5.5,57,10.55);
    const {x,rect,join,dot,label,draw}=b;
    rect(x(A),0,x(Y)-x(A),480,'#e7f0f4');
    for(const d of [-6,6])join([d,33],[d,81],light,1.2);
    join([0,33],[0,81],'#99b5bf',1,'4 6');
    join(A,Y,grey,1.5,'3 5');
    const hue = i=>i>10&&i<=end?c:ink;
    for(let i=1;i<=n;i++)join(path[i-1],path[i],hue(i),i>10&&i<=end?4.5:3);
    for(const p of [R,A,[4,55]])if(!path.some(v=>key(v)===key(p)))dot(p,grey,3.4);
    dot(R,which===2?blue:grey,8,'none',1.7);
    for(const [i,p] of path.entries())dot(p,hue(i),i===0||i===n?6:4.1,i===0||i===n?ink:'white');
    for(const d of [-1,1])join([-.36,59+d*.36],[.36,59-d*.36],orange,2.8);
    if(at>0)join(path[at-1],path[at],orange,5.3);
    dot(path[at],orange,9.5,'none',2.4);
    dot(path[at],orange,4,orange);
    label(P,'5',18,6);label(Q,'7',-19,5);label(R,'R',0,26,blue);
    label(X,'X',-3,-12);label(A,'A',-3,24);
    label(Y,'Y',19,6);label(M,'M',-4,23,orange);
    draw(labels[which]+'. Ten jumps to X, '+(n-16)+' from X to Y and six more to port seven. Current landing '+coord(path[at])+'.');
    put('note','Near radius 73 million. The farmers share the shaded strip. The orange ring follows the impala. The distance from A to Y is twelve.');
    put('heading',['Where can we cut a jump?','A different first landing','What does a visit cost?'][which]);
    put('why',[
      'From X we go to A. With two jumps of at most six units we could then get to Y only by landing at the midpoint M. Both its original coordinates are divisible by five. Try leaving out A.',
      'From X we can land straight at (−4, 63). We have changed where we enter the shared group. The two farmers can still call it port six.',
      'From (1, 60) we can jump down six units to R. We now need two jumps to reach Y. We have added two jumps to the shortest possible walk.'
    ][which]);
    put('total','10 + '+(n-16)+' + 6 = '+n+' jumps');
    put('where',at?'Jump '+at+' of '+n:'At the start');
    put('stats',at?edgeName([path[at-1],path[at]]):'Start at '+coord(P));
    const p=path[at], a=path[Math.max(at-1,0)];
    const dx=Math.abs(p[0]-a[0]),dy=Math.abs(p[1]-a[1]);
    const hint=at===10?' We are at X. Try the next jump.':at===end?' The last six jumps are the same in all three walks.':
      key(p)===key(R)?' This is the representative.':at===n?' We have reached the representative of port seven.':'';
    put('detail',at?'Squared length '+dx+'² + '+dy+'² = '+sq(a,p)+' ≤ 36.'+hint:
      'The representatives of ports five and seven are the same in all three walks.');
    put('reset',at===10?'Finish the walk':'Return to X');
    return n;
  }

  function proofView() {
    const {p,q,r,s,a,b,edges}=tables[which];
    const t=Math.max(r,s), left=Math.min(r,at), right=Math.min(s,at);
    const leftPoints=[],rightPoints=[];
    for(const [k,n] of a)if(n<=left)leftPoints.push(sites.get(k));
    for(const [k,n] of b)if(n<=right)rightPoints.push(sites.get(k));
    const g=board(-3.5,46.5,5.9);
    const {x,y,rect,join,dot,label,draw}=g;
    function show(v,c,shape) {
      for(const [i,u] of v.entries())for(const w of v.slice(i+1))if(sq(u,w)<=36)join(u,w,light,1.3);
      for(const u of v) {
        if(shape==='circle')dot(u,c,3.7,c,0);
        else rect(x(u)-3.5,y(u)-3.5,7,7,c);
      }
    }
    show(leftPoints,teal,'circle');show(rightPoints,blue,'square');
    if(at===t+1){
      for(const [u,v] of edges)join(u,v,orange,3.4);
      const marked=new Map(edges.flat().map(u=>[key(u),u]));
      for(const u of marked.values())dot(u,orange,4,orange,0);
    }
    for(const [u,c] of [[p,teal],[q,blue]]){
      dot(u,c,8,'none',2);
      label(u,mark(u),u===P?-10:-20,u===P?24:6,c);
    }
    const summary=leftPoints.length+' from '+mark(p)+'  ·  '+rightPoints.length+' from '+mark(q)+'  ·  0 in common';
    draw('The two searches. '+summary+'. '+(at===t+1?plural(edges.length,'connecting jump')+'.':''));
    put('note','Green dots start at '+mark(p)+'. Blue squares start at '+mark(q)+'. Each ring marks a starting prime. All possible landings are included at each step.');
    put('heading',['Could eighteen jumps suffice?','How far is the detour?','And how far from R to seven?'][which]);
    put('why','Give one impala '+plural(r,'jump')+' from '+mark(p)+' and the other '+plural(s,'jump')+' from '+mark(q)+'. If we could do it in '+(r+s)+' jumps or fewer, they could meet. Their lists have no common prime.');
    put('total',r+' + '+s+' + 1 = '+(r+s+1)+' jumps');
    put('where',at===t+1?'Join the two searches':'Allow up to '+plural(left,'jump')+' and '+plural(right,'jump'));
    put('stats',summary);
    put('detail',at===t+1
      ?'In orange we see '+plural(edges.length,'possible joining jump')+'. For example, '+edgeName(edges[0])+' has squared length '+sq(...edges[0])+'.'
      :at===t?'The lists are disjoint. Allow just one further jump to get from one list to the other.'
      :'Each step adds every prime within six units of a prime already reached. Both starting points count.');
    put('reset',at===t+1?'Start both searches':'Show the joining jumps');
    return t+1;
  }

  function render(){
    attr('walk','aria-pressed',!proving);
    attr('proof','aria-pressed',proving);
    attr('select','aria-label',proving?'Choose two starting primes':'Choose a walk');
    for(const [i,id] of choices.entries()){
      put(id,(proving?pairs:labels)[i]);
      attr(id,'aria-pressed',i===which);
    }
    const limit=proving?proofView():walkView();
    el('step').max=String(limit);
    el('step').value=String(at);
    attr('step','aria-valuetext',el('where').textContent);
    el('prev').disabled=at===0;
    el('next').disabled=at===limit;
  }

  function select(proof,choice) {
    which=choice; proving=proof;
    const entry=tables[which];
    at=proving?Math.max(entry.r,entry.s):[11,11,13][which];
    render();
  }
  function adjust(position) {
    const n=Math.round(position);
    if(Number.isFinite(n))at=Math.max(0,Math.min(n,Number(el('step').max)));
    render();
  }
  click('walk',()=>select(false,0));
  click('proof',()=>select(true,0));
  for(const [i,id] of choices.entries())click(id,()=>select(proving,i));
  click('prev',()=>adjust(at-1));
  click('next',()=>adjust(at+1));
  click('reset',()=>{
    const end=Number(el('step').max);
    adjust(proving?(at===end?0:end):(at===10?end:10));
  });
  el('step').addEventListener('input',()=>adjust(el('step').value));
  render();
  return ()=>({proving,which,at});
}
