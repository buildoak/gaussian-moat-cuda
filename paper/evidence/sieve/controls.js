let p=5;
const el=id=>document.getElementById(id);
function resize(){
  if(parent!==window)parent.postMessage({type:'moat-sieve-height',height:document.querySelector('main').offsetHeight},'*');
}
function update(){
  const a=Number(el('column').value);
  const r=table.get(p),offsets=rows(a,p),hits=series(a,p);
  const n=xs.reduce((u,x)=>u+series(x,p).length,0);
  const why=r===null?
      'On division by 3 the only possible square remainders are 0 and 1. The only way to get back to zero is to add two zeroes.':
      r+'² + 1 = '+(r*r+1)+', a multiple of '+p+'. So I can take '+r+' times the column number, or its negative, and then go up and down by '+p+'.';
  let choose;
  if(r===null)choose=a%p===0?
       'Column '+a+' is a multiple of 3. Take every row that is a multiple of 3.':
       'Column '+a+' is not a multiple of 3. Nothing to cross out.';
  else choose=a+' × '+r+' = '+a*r+'. '+
    (offsets.length===1?'Both signs give remainder 0. Cross each dot out only once.':
        'The rows we need leave remainders '+offsets.join(' and ')+' on division by '+p+'.');
  el('why').textContent=why;
  el('choose').textContent=choose;
  el('hits').textContent=hits.length?'In this column cross out '+hits.join(', ')+'.':'No hits in this column.';
  el('picked').textContent=n+' of the 169 dots crossed out. '+
      (series(45,p).includes(1118)?'We caught the circled dot.':'The circled dot survives this test.');
  el('plot').innerHTML=grid(p,a);
  el('plot').setAttribute('aria-label','Divisor '+p+'. '+n+' sites removed. Column '+a+'. '+el('hits').textContent);
  el('a').textContent=String(a);
  for (const btn of document.querySelectorAll('button[data-p]'))btn.setAttribute('aria-pressed',String(Number(btn.dataset.p)===p));
  resize();
}
for (const btn of document.querySelectorAll('button[data-p]')){
  btn.onclick=()=>{
    p=Number(btn.dataset.p);
    if(p===409)el('column').value='45';
    update();
  };
}
el('column').oninput=update;
document.querySelector('details').addEventListener('toggle',resize);
window.addEventListener('resize',resize);
if(window.ResizeObserver)new ResizeObserver(resize).observe(document.querySelector('main'));
update();
