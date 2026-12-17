'use strict';
let mode='full';
const el=id=>document.getElementById(id);
const M=()=>Number(el('limit').value);
function render() {
  const state=resume(M(),mode);
  const hit=state.paths.has(target);
  const actual=resume(M(),'full').paths.has(target);
  const ok=actual===hit;
  el('out').textContent=M();
  el('limit').setAttribute('aria-valuetext','Maximum norm '+M());
  for (const key of document.querySelectorAll('[data-mode]'))
    key.setAttribute('aria-pressed',String(mode===key.dataset.mode));
  for (const key of document.querySelectorAll('[data-limit]'))
    key.setAttribute('aria-pressed',String(M()===Number(key.dataset.limit)));
  const why=mode==='full'?(hit?
    'We go out to (7, 18). On the way back we use two old primes, (4, 15) and (2, 15). We knew they were connected even when we couldn’t get to either of them.':
    'Q is on the page. But we need one of two other primes to get into its group. Try moving from 372 to 373.'):
    mode==='seed'?'From (1, 14) I can go straight up to Q. Can you show me how I got to (1, 14) from zero inside the old disk?':
    mode==='drop'?'I threw away the three old primes which I couldn’t get to. Try making the new disk as big as you like. I shall still be missing a piece of the way back.':
    'I kept the four primes, but forgot how they were connected. I added just the jumps with at least one new landing. Try this at 373.';
  const status=mode==='full'?'Correct continuation.':ok?'Right answer here, with a broken rule.':
    hit?'We have invented a route.':'We have lost the route.';
  el('detail').classList.toggle('wrong',!ok);
  el('detail').innerHTML='<h2>'+(hit?'Q reached.':'Q still out of reach.')+'</h2>'+
    '<p id="status">'+status+'</p><p>'+why+'</p><small>Look for (7, 18). It turns red when its norm, 7² + 18² = 373, fits.</small>';
  el('map').innerHTML=picture(state);
}
document.querySelectorAll('[data-mode]').forEach(b=>b.onclick=()=>{mode=b.dataset.mode;render();});
document.querySelectorAll('[data-limit]').forEach(b=>b.onclick=()=>{el('limit').value=b.dataset.limit;render();});
el('limit').oninput=render;
render();
if(parent!==window&&typeof ResizeObserver!=='undefined')new ResizeObserver(()=>parent.postMessage({
  type:'moat-seam-height',height:Math.ceil(document.body.getBoundingClientRect().height)
},'*')).observe(document.body);
