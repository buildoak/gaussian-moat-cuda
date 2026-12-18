import {readFileSync,writeFileSync} from 'node:fs';
import {Script} from 'node:vm';
import assert from 'node:assert/strict';
import {row,bases,powers} from './rows.mjs';

const file=n=>new URL(n,import.meta.url), read=n=>readFileSync(file(n),'utf8');
const fromLean=read('../../../formal/TileOp/TwelveBases.lean')
  .match(/theorem rows : bases\.map line =\s*(\[\[.+?\]\]) := by/s);
const baseList=read('../../../formal/TileOp/Twelve.lean')
  .match(/def bases : List Nat := (\[[^\]]+\])/);
assert.deepEqual(bases,JSON.parse(baseList[1]));
const data=bases.map(row);
assert.deepEqual(data.map(d=>d.values),JSON.parse(fromLean[1]));
assert.deepEqual(data.filter(d=>d.passes).map(d=>d.a),[13,29]);
assert.deepEqual([2,5,7].map(a=>row(a).left),[73,41,137]);
// Direct integer powers, including the last column. No use of the modular
// exponentiation loop which produced the page.
for (const d of data) {
  for (let i=0;i<4;i++) {
    assert.equal(powers[i],51255*2**i);
    assert.equal(BigInt(d.a)**BigInt(powers[i]) % 410041n, BigInt(d.values[i]));
  }
  assert.equal(d.values.at(-1),1);
  assert.equal(d.values[d.i+1],1);
  assert.equal(d.left*d.right,410041);
  for (const sign of [-1,1]) {
    const answer=sign===-1?d.left:d.right;
    assert.equal(410041 % answer,0);
    assert.equal((d.root+sign)%answer,0);
    assert.equal(answer===410041 || answer===1,d.passes);
  }
}
assert.throws(()=>row(1));

const navy='#143548',teal='#006055',rust='#A8411A',muted='#466271';
const fmt=x=>x.toLocaleString('en-US');
const out=[
'<svg xmlns="http://www.w3.org/2000/svg" width="880" height="469" viewBox="0 0 880 469" role="img" aria-labelledby="t d">',
'<title id="t">One square back</title>',
'<desc id="d">Working modulo 410041, three bases lead to square roots of one different from plus and minus one. Taking the greatest common divisor after subtracting one gives 73, 41 and 137. The fourth gives minus one.</desc>',
'<rect width="880" height="469" fill="white"/>',
'<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" text-anchor="middle">'
];
function text(x,y,label,size=20,color=navy,bold=false,align='middle') {
  out.push('  <text x="'+x+'" y="'+y+'" text-anchor="'+align+'" font-size="'+size+
    '" fill="'+color+'" font-weight="'+(bold?700:400)+'">'+label+'</text>');
}
function path(d,color,width=1.5) {
  out.push('  <path d="'+d+'" stroke="'+color+'" fill="none" stroke-width="'+width+
    '" stroke-linecap="round" stroke-linejoin="round"/>');
}
text(22,35,'Square the number. Keep the remainder.',26,navy,true,'start');
text(855,35,'Divide by 410,041',19,muted,false,'end');
path('M22 54H855',navy,1.7);
const xs=[161,323,485,647];
text(48,87,'Base',18,muted);
text(404,82,'Exponent',16,muted);
path('M102 76H343 M465 76H706','#c5d6db');
xs.forEach((x,j)=>text(x,113,fmt(powers[j]),19,muted,true));
text(797,87,'Factor',18,muted);
text(797,112,'from x − 1',16,muted);
path('M22 131H855 M735 72V354','#c5d6db');
for (const [i,b] of [2,5,7,13].entries()) {
  const d=row(b), y=158+i*56, color=d.passes?teal:rust;
  text(48,y+8,b,23,navy,true);
  const box=xs[d.i];
  out.push('  <rect x="'+(box-58)+'" y="'+(y-20)+'" width="116" height="40" rx="6" fill="'+
           (d.passes?'#DEF1EB':'#FFF0E2')+'" stroke="'+color+'"/>');
  xs.forEach((x,j)=>{
    text(x,y+8,fmt(d.values[j]),22,j===d.i?color:navy,j===d.i);
    if (j===3) return;
    const tx=x+65;
    path('M'+tx+' '+y+'h32 m-7 -6l7 6 -7 6',j===d.i?color:'#839fa7',j===d.i?2.5:1.5);
  });
  text(797,y+8,d.passes?'none':fmt(d.left),22,color,true);
  if (i!==3) path('M22 '+(y+28)+'H855','#e3ecec');
}
path('M22 354H855',navy,1.7);
text(22,388,'Box the x immediately before the first 1 in each row.',20,navy,true,'start');
text(22,423,'In the first row, x² leaves 1. The greatest common divisor of x − 1 and 410,041 is 73.',19,navy,false,'start');
text(22,450,'In the last row x is simply −1 modulo 410,041. We learn nothing from that base.',19,navy,false,'start');
out.push('</g>','</svg>','');
const page=read('page.html').replace('/* model */',()=>read('rows.mjs').replaceAll('export ','').trim());
assert(!/<(?:script|link|img|iframe)\b[^>]*\b(?:src|href)=/.test(page));
new Script(page.match(/<script>([\s\S]*?)<\/script>/)[1]);
for (const [name,value] of [['index.html',page],['four-rows.svg',out.join('\n')]]) {
  if(process.argv.length===3 && process.argv[2]==='--check') {
    assert(value===read(name),name+' changed. Run node build.mjs');
  } else if (process.argv.length===2) writeFileSync(file(name),value);
  else throw Error('Usage: node build.mjs [--check]');
}
console.log('All 48 remainders agree with the table in Lean and direct powers. Two strong tests pass.');
