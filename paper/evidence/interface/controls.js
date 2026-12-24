const $=id=>document.getElementById(id);
const buttonsList=[...document.querySelectorAll('[data-join]')];
const presets=[...document.querySelectorAll('[data-preset]')];
let selected=0, old=[16,0], extra=0, revealed=false;
function show(){
  const [a,b]=old, c=compare(a,b,extra,revealed);
  $('question').textContent=selected<0?'Choose any old joins under A and B. Now ask the same question of both drawings.':cases[selected][3];
  presets.forEach(btn=>btn.setAttribute('aria-pressed',String(Number(btn.dataset.preset)===selected)));
  for(const [j,k] of ['A','B'].entries()){
    $('view'+k).innerHTML=picture(old[j],extra,k);
    $('answer'+k).textContent=crossing(old[j]|extra)?'Connected':'Separate';
    $('answer'+k).className=crossing(old[j]|extra)?'on':'';
  }
  for(const button of buttonsList){
    const g=button.dataset.side==='new'?extra:old[Number(button.dataset.side)];
    button.setAttribute('aria-pressed',String(has(g,Number(button.dataset.join))));
  }
  $('result').textContent=c.result;
  $('detail').textContent=c.detail;
  $('choose').disabled=revealed&&c.choices.length===0;
  $('clear').disabled=extra===0&&!revealed;
  $('choose').textContent=revealed&&c.choices.length?'Next test':'Find a difference';
}
for(const button of buttonsList)button.addEventListener('click',()=>{
  const j=Number(button.dataset.join), side=button.dataset.side;
  if(side==='new')extra^=1<<j;
  else {old[Number(side)]^=1<<j;selected=-1;}
  revealed=false;
  show();
});
for(const button of presets)button.addEventListener('click',()=>{
  selected=Number(button.dataset.preset);
  old=cases[selected].slice(0,2);
  extra=0;revealed=false;show();
});
$('choose').addEventListener('click',()=>{
  const d=distinguish(...old);
  if(d.length)extra=d[revealed?(d.indexOf(extra)+1)%d.length:0];
  revealed=true;
  show();
});
$('clear').addEventListener('click',()=>{extra=0;revealed=false;show();});
$('check').addEventListener('click',()=>{revealed=true;show();});
show();
