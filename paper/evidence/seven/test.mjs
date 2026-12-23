// Exercise the actual single-file page, including every click target and
// every change of side on the saved walk. No server required.
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read=p=>readFileSync(new URL(p,import.meta.url),'utf8');
const html=read('index.html');
const nodes=new Map();
function node(){return {dataset:{},style:{},focus(){this.focused=true;},setAttribute(k,v){this[k]=v;},addEventListener(k,v){this[k]=v;}};}
for(const m of html.matchAll(/ id="(\w+)"/g)) {
  assert(!nodes.has(m[1]));
  nodes.set(m[1],node());
}
const turns=Array.from(html.matchAll(/ data-jump="(\d+)"/g),m=>({...node(),jump:Number(m[1])}));
const buttons=Array.from(html.matchAll(/ data-pos="(\d+)"/g),m=>({...node(),n:Number(m[1])}));
const get=s=>nodes.get(s);
const doc={getElementById:get,querySelectorAll:s=>s==='[data-jump]'?turns:s==='[data-pos]'?buttons:null};
const code=html.split('<script>')[1].split('</script>')[0];
const show=Function('document',code.replace('\npencil(document,','\nreturn pencil(document,'))(doc);

assert.equal(show().board.jump,437);
assert.match(get('choice').textContent,/V = \(53,927,528, 59,093,251\)/);
assert.equal(get('value').textContent,'Norm 6,400,190,589,939,785 = 5 × 1,280,038,117,987,957');
assert.equal(get('result').dataset.kind,'hole');
assert.equal(buttons.length,112);
assert.deepEqual(turns.map(q=>q.jump),[378,430,437,440,520,753,1996]);
const rows=JSON.parse(read('windows.json')), positions=JSON.parse(read('walk.json')).path;
let tried=0;
for(const [k,t] of turns.entries()){
  t.click();
  const {current,board}=show();
  assert.equal(current,k);
  assert.deepEqual(board,rows[k]);
  assert.equal(board.level,6-k);
  assert.deepEqual(positions[t.jump],{a:board.point[0],b:board.point[1]});
  assert.equal(turns.filter(q=>q['aria-pressed']==='true').length,1);
  assert.equal(t['aria-pressed'],'true');
  assert.ok(parseFloat(get('cut').style.left)>0&&parseFloat(get('cut').style.left)<100);
  const all=new Set();
  for(const [i,b] of buttons.entries()){
    const {dx,dy,tag,divisor,x,y}=b.click();
    const crossing=(x<53927534)!==(board.point[0]<53927534);
    assert.equal(i,b.n);
    assert.equal(i,show().at);
    assert.equal(b.tabIndex,0);
    assert.equal(b['aria-pressed'],'true');
    assert.ok(dx*dx+dy*dy<=36 && dx*dx+dy*dy>0);
    assert.deepEqual([dx,dy,tag,divisor],board.cells[i]);
    assert.equal(get('result').dataset.kind,b.dataset.kind);
    assert.match(get('choice').textContent,new RegExp(x.toLocaleString('en-US')));
    if(tag===-1)assert.equal((BigInt(x)**2n+BigInt(y)**2n)%BigInt(divisor),0n);
    else assert.equal(Math.abs(board.level-tag),Number(crossing));
    all.add(dx+','+dy);
    tried++;
  }
  assert.equal(all.size,112);
  for(const [id,j] of [['back',-1],['forward',1]]){
    const {x,y}=get(id).click();
    assert.deepEqual(positions[t.jump+j],{a:x,b:y});
  }
  assert.equal(get('six').click().dx,-6);
  let moved=false;
  buttons[show().at].keydown({key:'ArrowRight',preventDefault(){moved=true;}});
  assert(moved&&buttons[show().at].focused);
  assert.equal(board.cells[show().at][0],-5);
  buttons[show().at].keydown({key:'ArrowLeft',preventDefault(){}});
  assert.equal(board.cells[show().at][0],-6);
}
console.log('PASS',tried,'landing choices, 14 steps on the walk and keyboard movement.');
