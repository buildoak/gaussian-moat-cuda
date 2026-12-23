// Test the actual offline file. Require agreement with the threaded calculation.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const html=readFileSync(new URL('index.html',import.meta.url),'utf8');
const nodes=new Map();
for(const m of html.matchAll(/ id="(\w+)"/g)) {
  assert(!nodes.has(m[1]));
  nodes.set(m[1],node());
}
function node(){return {dataset:{},setAttribute(k,v){this[k]=v;},addEventListener(k,v){this[k]=v;}};}
const buttons=Array.from(html.matchAll(/ data-column="(\d)"/g),m=>({...node(),number:Number(m[1])}));
assert.deepEqual(buttons.map(b=>b.number),[0,1,2,3,4,5,6]);
const get=k=>nodes.get(k);
const doc={getElementById:get,querySelectorAll:s=>s==='[data-column]'?buttons:null};
const code=html.split('<script>')[1].split('</script>')[0];
const {desk,piles,sweep,show}=Function('document',code.replace('postOffice(document);',
   'return {desk,piles,sweep,show:postOffice(document)};'))(doc);

assert.deepEqual([...show().seen],[1,0,3]);
assert.equal(get('unread').textContent,'4');
assert.equal(get('verdict').textContent,'Still open');
assert.equal(buttons[0].disabled,true);
assert.equal(buttons[3].dataset.state,'Waiting');
assert.equal(buttons[2].disabled,false);
buttons[2].click();
assert.equal(get('verdict').textContent,'Yes after 16 letters');
get('undo').click();
assert.equal(get('verdict').textContent,'Still open');
get('r48').click();
assert.equal(get('unread').textContent,'5');
get('reverse').click();
assert.equal(get('verdict').textContent,'No after 30 letters');
assert.equal(get('peak').textContent,'30');
get('start').click();
assert.equal(get('receipt').hidden,true);
assert.equal(get('undo').disabled,true);
get('r47').click();
for(const i of [0,1,2,4,5,6,3]) buttons[i].click();
assert.equal(get('peak').textContent,'16');
assert.match(get('report').textContent,/done it/);
assert.equal(get('verdict').textContent,'Yes after 28 letters');

const runs=JSON.parse(execFileSync(process.execPath,[fileURLToPath(new URL('../letters/order.mjs',import.meta.url)),'--json'],{encoding:'utf8'}));
assert.equal(runs.length,6);
for(const [k,r] of runs.entries()) {
  get('r'+r.R).click();
  get(['straight','pairs','reverse'][k%3]).click();
  const s=show();
  assert.deepEqual(s.steps.map(t=>({i:t.i,unread:t.before,readThrough:t.end,waiting:t.waiting,delivered:t.delivered})),r.arrivals);
  assert.deepEqual([s.peak,s.frontier,s.verdict.crossing,s.verdict.after],[r.peak,r.classes,r.yes,r.decision?.delivered??r.delivered]);
  assert.equal((get('history').innerHTML.match(/class="key"/g)||[]).length,1);
  assert.doesNotMatch(get('history').innerHTML,/undefined|NaN/);
}
function *perms(ids) {
  if(!ids.length) {yield [];return;}
  for(const i of ids) for(const rest of perms(ids.filter(j=>j!==i))) yield [i,...rest];
}
for(const R of [47,48]) {
  const boxes=piles(R), sizes=boxes.map(x=>x.length);
  const serial=sweep(boxes.flat());
  const n=sizes.reduce((s,x)=>s+x,0);
  assert.throws(()=>desk(boxes,[0,1,0]),/bad delivery/);
  assert.throws(()=>desk(boxes,[7]),/bad delivery/);
  let count=0, last=0, least=Infinity;
  for(const seq of perms(boxes.map((_,i)=>i))) {
    const d=desk(boxes,seq);
    // By time t, the largest gap-free prefix consists of all columns
    // smaller than the least column that is still in the post.
    let peak=0, first;
    for(let t=1;t<=seq.length;t++) {
      const sent=n-seq.slice(t).reduce((s,i)=>s+sizes[i],0);
      const through=k=>Math.min(7,...seq.slice(k));
      const read=k=>sizes.slice(0,through(k)).reduce((s,x)=>s+x,0);
      const row=d.steps[t-1];
      const before=sent-read(t-1);
      assert.equal(row.before,before);
      assert.equal(row.waiting,sent-read(t));
      assert.equal(row.end,through(t)-1);
      assert.equal(row.live,serial[through(t)].marks.length);
      assert.equal(row.yes,serial[through(t)].yes);
      if(first==null && (through(t)===7 || serial[through(t)].yes)) first=sent;
      peak=Math.max(peak,before);
    }
    assert.equal(d.peak,peak);
    assert.equal(d.verdict.after,first);
    assert.equal(d.verdict.crossing,R===47);
    assert.equal(d.frontier,5);
    assert.equal(d.waiting,0);
    ++count;
    if(first===n) {++last;least=Math.min(least,peak);}
  }
  assert.deepEqual([count,last,least],R===47?[5040,2880,16]:[5040,5040,5]);
  console.log('R =',R,'·',count,'orders ·',last,'require the last delivery · smallest peak in those orders',least);
}
