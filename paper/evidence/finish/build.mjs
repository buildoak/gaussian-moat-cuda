import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {recover, norm} from '../../figures/metre.mjs';

const data=recover();
// Work in millionths for the printed gaps. The exact inequality for a
// finished walk is (R² + K − n)² ≤ 4R²K, here with R² > n.
const R=855184849n;
data.gaps=['T','U','V'].map((name,i)=>{
  const n=norm(data[name].at(-1));
  const million=1000000n;
  let lo=6n*million, hi=8n*million;
  const test=m=>(R*million-m)**2n - n*million**2n;
  while(hi-lo>1n){
    const m=(lo+hi)/2n;
    if(test(m)>0n)lo=m;
    else hi=m;
  }
  assert(test(lo)>0n && test(hi)<0n);
  const first=[42,48,51][i];
  for(let k=40n;k<=51n;k++){
    assert.equal((R**2n+k-n)**2n<=4n*k*R**2n, k>=first);
  }
  return {first,micro:Number(lo)};
});
const read=name=>readFileSync(new URL(name,import.meta.url),'utf8');
const html=read('page.html')
  .replace('<!-- poster -->',()=>read('../../figures/last-metre.svg'))
  .replace('/* data */',()=>JSON.stringify(data))
  .replace('/* app */',()=>read('controls.js').trim());
assert(!/<(?:script|link|iframe|img)\b[^>]*\b(?:src|href)=/.test(html));
if(process.argv[2]==='--check'){
  assert(html===read('index.html'),'run node build.mjs to update the page');
  const scale=1000n;
  for(let k=0;k<=1000;k++){
    const r=855184848n*scale+BigInt(k);
    for(const [i,key] of ['T','U','V'].entries()){
      const n=norm(data[key].at(-1));
      const a=(r**2n+40n*scale**2n-n*scale**2n);
      const fits=a<=0n || a**2n<=160n*scale**2n*r**2n;
      assert.equal(fits,data.ends[i]>=k*1e9);
    }
  }
  console.log('All 3,003 slider comparisons and the three gap thresholds agree with the squared collar inequalities.');
}else{
  assert.equal(process.argv.length,2,'use node build.mjs [--check]');
  writeFileSync(new URL('index.html',import.meta.url),html);
}
