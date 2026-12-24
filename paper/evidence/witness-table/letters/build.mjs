// Render the offline experiment and its printable answer. No network or npm.
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {compute,graph,address,testSize} from './model.mjs';

const url=s=>new URL(s,import.meta.url);
const read=f=>readFileSync(url(f),'utf8');
const check=process.argv[2]==='--check';
assert.equal(process.argv.length,check?3:2,'node build.mjs [--check]');
const py=process.env.PYTHON||'python3';
const output=file=>execFileSync(py,['-B',fileURLToPath(url(file))],{encoding:'utf8'});
assert.equal(output('../letters.py'),read('../letters.txt'));
const fields=JSON.parse(output('farms.py'));
const examples=fields.map(compute);
const scans=[[97,96],[99,98],[7,6],[3,2]];
const change=[[],[],[5,7,11],[5,9]];
for(const [j,m] of examples.entries()){
  assert.deepEqual(m.changed,change[j]);
  assert.equal(m.first.length,1);
  assert.equal(m.second.length,[1,204,1,42][j]);
  for(const [i,r] of m.letters.entries()){
    assert.equal(r.stats[2],scans[j][i]);
    assert.deepEqual(r.stats,m.field.counts[i]);
    assert.equal(Buffer.from(r.bytes).toString('hex'),m.field.packets[i]);
    for(const close of [true,false])
      assert(!/undefined|NaN|Infinity/.test(graph(m,Boolean(i),close,m.changed[0]??12)));
  }
  const ports=a=>a.slots.map(s=>s.pts);
  assert.deepEqual(ports(m.letters[0]),ports(m.letters[1]));
  for(let i=0;i<256;i++)assert(!/undefined/.test(address(m,i)));
}
let hit=[];
for(let s=1n;s<=10000n;s++)if(testSize(s).ok)hit.push(s);
assert.deepEqual(hit,[24n]);
assert.deepEqual(testSize(24n),{x:14n,y:17n,p:'top',q:'right',z:'inside',ok:true});
const data=fields.map(({corner,z,dots,side})=>({corner,z,dots,side}));
const code=read('model.mjs').replaceAll(/^export /gm,'');
const html=read('experiment.html').replace('/* INPUT */',()=> 'const data='+JSON.stringify(data)+';')
  .replace('/* MODEL */',()=>code).replace('/* PLAYER */',()=>read('page.js'));
assert(!/undefined|NaN|\/\* (INPUT|PLAYER|MODEL) \*\//.test(html));
assert.equal(html.match(/<\/script>/g).length,1);
function store(name,value){
  if(check)assert.equal(value,read(name),'Rebuild '+name);
  else writeFileSync(url(name),value);
}
store('index.html',html);

const m=examples[2];
const plot=graph(m,true).replace('<svg ','<svg x="0" y="30" width="500" height="500" ');
const ink='#173744',green='#087469',blue='#285d9d',red='#b04120';
const label=(x,y,s,c=ink,bold=400,sz=23,h='start')=>`<text x="${x}" y="${y}" fill="${c}" font-weight="${bold}" font-size="${sz}" text-anchor="${h}">${s}</text>`;
let body=plot;
body+=label(250,24,'Same eleven ports',ink,700,26,'middle');
body+=label(532,24,'Are they connected?',ink,700,26);
body+=label(534,79,'Byte')+label(658,79,'Port')+label(829,79,'Primes',ink,400,22,'middle')+label(937,79,'Add Z',red,400,22,'middle');
for(let i=4;i<15;i++){
  const y=117+(i-4)*30, pos=address(m,i);
  const c=i===7?green:i===14?blue:ink;
  const wt=c===ink?400:700;
  const [a,b]=m.letters.map(r=>r.bytes[i]);
  if(a!==b)body+=`<rect x="522" y="${y-23}" width="454" height="30" fill="#fcf1e5"/>`;
  body+=label(583,y,i,ink,400,22,'end')+label(617,y,pos,c,wt,21);
  body+=label(829,y,a,c,wt,22,'middle')+label(937,y,b,a===b?ink:red,a===b?400:700,22,'middle');
}
body+=label(529,469,'P is at the top. Q is on the right.',ink,700,22);
body+=label(529,505,'Z is on neither strip.',red,700,22);
const image=`<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="540" viewBox="0 0 1000 540" role="img" aria-labelledby="t d">
<title id="t">Can I see the road with a smaller farm?</title>
<desc id="d">With side 24, P is in the third port at the top and Q the third on the right. Adding Z makes their labels equal. Bytes 7 and 14 now both say 4. Bytes 5 and 11 also change because one group has been renumbered.</desc>
<rect x="0" y="0" width="1000" height="540" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif">
${body}
</g>
</svg>
`;
store('letter.svg',image);
console.log('Two sizes, two farms, two drawings per farm. All 2,048 bytes agree with Python.');
