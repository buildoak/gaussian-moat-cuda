// Replay every selection in all three collars from the recorded components.
import {R,norm,success,inside,name,position,draw,result} from './bet.mjs';
import {readFileSync,writeFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

const file=n=>new URL(n,import.meta.url),read=n=>readFileSync(file(n),'utf8');
const check=process.argv[2]==='--check';
assert(process.argv.length===(check?3:2),'node build.mjs [--check]');
const csv=read('../../../verification/compare-curves/starts.csv');
assert.equal(createHash('sha256').update(csv).digest('hex'),
  '93e47ad3127d10681a9d113ba84a0535a5f70bc30ef3f8de45864d59e4d8a219');
const report=JSON.parse(read('../../../verification/compare-curves/below.json'));
const points=csv.trimEnd().split('\n').slice(1).map(s=>s.split(',').map(Number));
assert.equal(points.length,81);
const spots=position(points);
const seen=new Set();
let tested=0;
for(const [k,w] of [575163,575162,575161].entries()){
  const r=R-w,a=points.filter(p=>inside(p,r)),yes=a.filter(p=>success(p,r));
  assert.equal(a.length,[54,53,62][k]);
  assert.deepEqual(yes.map(name),[[],['P'],['P','Q']][k]);
  assert.deepEqual(report.collars[k],{width:w,outside:a.length,starts:yes.map(p=>p.slice(0,2))});
  for(const [i,p] of points.entries()){
    assert(p.length===4&&p.every(Number.isSafeInteger));
    const n=norm(p),[x,y,size,top]=p;
    assert(n===Number(BigInt(x)**2n+BigInt(y)**2n)&&Number.isSafeInteger(n));
    assert(!i||norm(points[i-1])<n);
    if(size)assert(size>0&&n<=top&&top<=(report.max_norm_in_components)&&(R-6)**2>top);
    else assert.deepEqual(report[name(p)==='P'?'first':'second'],[x,y,n]);
    const ok=BigInt(r)**2n<=BigInt(n)&&BigInt(n)<=BigInt(r+6)**2n;
    if(ok)seen.add(i);
    assert.equal(result(p,r)[0],!ok?'outside':size?'short':'across');
    const [u,v]=spots[i];
    assert(59<=u&&u<=701&&65<=v&&v<=146);
    for(const [a,b] of spots.slice(0,i))assert((u-a)**2+(v-b)**2>=15*15);
    for(const reveal of [true,false]){
      const plot=draw(points,spots,r,i,reveal);
      assert(!/NaN|undefined|Infinity/.test(plot));
      assert.equal(new Set(plot.match(/data-pick="\d+"/g)).size,81);
    }
    ++tested;
  }
}
assert.equal(seen.size,81);
const page=read('page.html').replace('/* model */',()=>read('bet.mjs').replaceAll('export ','').trim())
  .replace('/* data */',()=>JSON.stringify(points));
assert(!/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)=/.test(page));
const q=points.findIndex(p=>name(p)==='Q');
const pic='<svg xmlns="http://www.w3.org/2000/svg" width="760" height="236" viewBox="0 0 760 236" role="img" aria-labelledby="title desc">\n<title id="title">The 81 starts</title><desc id="desc">At width 575,162 the band includes P and misses Q. Each dot is at its distance from zero.</desc>\n<rect width="760" height="236" fill="white"/><g font-family="Arial, Helvetica, Liberation Sans, sans-serif">\n'+
  draw(points,spots,66294372,q,true).replaceAll('><','>\n<')+'</g></svg>\n';
for(const [f,value] of [['index.html',page],['selection.svg',pic]]){
  if(check)assert.equal(value,read(f),'run node build.mjs');
  else writeFileSync(file(f),value);
}
console.log(tested+' choices. The three widths give zero, one and two possible starts.')
