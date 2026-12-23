function pencil(document, rows) {
  const get=s=>document.getElementById(s), put=(s,v)=>{get(s).textContent=v;};
  const turns=[...document.querySelectorAll('[data-jump]')], buttons=[...document.querySelectorAll('[data-pos]')];
  const number=n=>n.toLocaleString('en-US'), pair=([a,b])=>'('+number(a)+', '+number(b)+')';
  const east=x=>x>=53927534;
  const kind=t=>t===-1?'hole':t===7?'stop':'pass';
  const shifts={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,1],ArrowDown:[0,-1]};
  const offset=(a,b)=>[a[0]-b[0],a[1]-b[1]];
  const shift=([dx,dy])=>[dx?Math.abs(dx)+(dx>0?' right':' left'):'',dy?Math.abs(dy)+(dy>0?' up':' down'):''].filter(Boolean).join(', ');
  let board,at,current;
  const find=([a,b])=>board.cells.findIndex(([x,y])=>x===a&&y===b);
  function choose(n) {
    if(n<0)return;
    at=n;
    buttons.forEach((b,i)=>{b.setAttribute('aria-pressed',String(n===i));b.tabIndex=n===i?0:-1;});
    const [dx,dy,tag,divisor]=board.cells[n];
    const [x,y]=[board.point[0]+dx,board.point[1]+dy];
    const jump=east(x)!==east(board.point[0]), pos=pair([x,y]);
    const norm=BigInt(x)**2n+BigInt(y)**2n;
    const preceding=pos===pair(board.before), following=pos===pair(board.after);
    const V=board.jump===437&&dx===-6&&dy===0;
    get('result').dataset.kind=kind(tag);
    put('choice',(V?'V = ':'')+pos+' · '+shift([dx,dy]));
    if(divisor){
      if(!(divisor>1&&BigInt(divisor)<norm&&norm%BigInt(divisor)===0n))throw Error('wrong divisor');
      if(tag!==-1||preceding||following)throw Error('excluded a point of the walk');
      put('answer',V?'So close. The last digit is 5.':'The impala cannot land here.');
      put('value','Norm '+number(norm)+' = '+number(divisor)+' × '+number(norm/BigInt(divisor)));
      put('why',V?'The squares of numbers ending in 8 and 1 end in 4 and 1. The norm is a multiple of five. Try stepping back to landing 436.':'Both coordinates are nonzero. The norm has a proper divisor, so this point cannot be a Gaussian prime.');
    } else if(tag===7){
      put('answer','We can let this one go.');
      put('value','Norm '+number(norm));
      put('why','Starting at Q, we would have spent six changes to reach set 6. This jump would take us to the other side again. The proof can stop here, whether we can land there or not.');
    } else {
      if(Math.abs(board.level-tag)!==Number(jump))throw Error('invalid change of set');
      put('answer',jump?'Across the line to set '+tag+'.':'Still in set '+tag+'.');
      put('value','Norm '+number(norm));
      put('why',preceding||following?'This is landing '+number(board.jump+(preceding?-1:1))+' on the actual walk. Its primality is checked separately. '+(jump?'One change of side.':'No change of side.'):'The set allows us to stand here for the lower bound. We can afford some extra landings, so membership alone will not tell us whether this point is a prime.');
    }
    return {dx,dy,tag,divisor,x,y};
  }
  function turn(k) {
    current=k;
    board=rows[k];
    turns.forEach((b,i)=>b.setAttribute('aria-pressed',String(k===i)));
    const {point,level,jump,cells}=board;
    put('ordinal','Change '+(k+1)+' of 7 · Landing '+number(jump));
    put('where',pair(point));
    put('explanation','Count from the destination Q, going backwards. We have '+(level===0?'yet to change sides.':'made '+level+' change'+(level===1?'':'s')+' of side.')+' We are in set '+level+'. '+(k===2?'Try going six units to the left.':'Choose any dot, or follow the walk by one step.'));
    put('centre',String(level));
    put('extra',k===0?'The 7s are outside our budget.':'');
    get('cut').style.left=((53927534-point[0]+6)/13*100)+'%';
    cells.forEach(([x,y,tag],i)=>{
      const b=buttons[i];
      b.dataset.kind=kind(tag);
      b.textContent=tag===-1?'×':String(tag);
      b.setAttribute('aria-label',shift([x,y])+'. '+(tag===-1?'Composite':tag===7?'Seventh change':'Set '+tag));
    });
    const holes=cells.filter(q=>q[3]).length;
    put('summary',holes+' of the 112 positions need a divisor here. The other '+(112-holes)+' satisfy the rule for the sets or take us beyond six changes.');
    return choose(find([-6,0]));
  }
  turns.forEach((b,i)=>b.addEventListener('click',()=>turn(i)));
  buttons.forEach((b,i)=>{
    b.addEventListener('click',()=>choose(i));
    b.addEventListener('keydown',e=>{
      const d=shifts[e.key];
      if(!d)return;
      e.preventDefault();
      let [x,y]=board.cells[i];
      x+=d[0];y+=d[1];
      if(!x&&!y){x+=d[0];y+=d[1];}
      const k=find([x,y]);
      if(k>=0){choose(k);buttons[k].focus();}
    });
  });
  get('back').addEventListener('click',()=>choose(find(offset(board.before,board.point))));
  get('forward').addEventListener('click',()=>choose(find(offset(board.after,board.point))));
  get('six').addEventListener('click',()=>choose(find([-6,0])));
  turn(2);
  return ()=>({current,at,board});
}
