import {readFileSync,writeFileSync,readdirSync} from 'node:fs';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';
import {farms,mail,compact,readAll,decode,rename,writeNames} from './numbers.mjs';
const url=p=>new URL(p,import.meta.url);
const read=p=>readFileSync(url(p),'utf8');

const letters=mail(farms(45,57)).map(({i,j,letter})=>[i,j,compact(letter)]);
assert.equal(letters.length,33);
// Check the alternative route at each shared strip. The pencil changes
// hands twice at the same point. No new landing is required.
const ring=farms(45,57);
const take=(i,j)=>ring.find(t=>t.i===i&&t.j===j);
const alt=[take(4,8),take(3,8),take(3,9),take(3,10)];
for(const [k,left,right,y] of [[0,2,3,47],[1,1,0,47],[2,1,0,49]]) {
  for(const [tile,f] of [[alt[k],left],[alt[k+1],right]]) {
    assert(tile.faces[f][1].some(p=>p.x===20 && p.y===y));
  }
}
for(const [tile,a,b] of [[alt[1],3,1],[alt[2],0,1]]) {
  const {lists}=decode(tile.letter);
  assert.equal(lists[a][1],lists[b][1]);
}
assert.equal(decode(alt[0].letter).mark(decode(alt[0].letter).lists[2][1]),1);
assert.equal(decode(alt[3].letter).mark(decode(alt[3].letter).lists[0][1]),2);
for(const mode of ['all','middle','split','one'])assert.equal(readAll(letters,mode),mode!=='split');
const pair={};
const root='../release/measurements/';
const captures=readdirSync(url(root)).filter(f=>f.endsWith('.capture.gz'));
assert.equal(captures.length,4);
for(const f of captures){
  const data=gunzipSync(readFileSync(url(root+f)));
  assert.equal(createHash('sha256').update(data).digest('hex'),f.split('.')[0]);
  const tiles=JSON.parse(data).tiles;
  for(const [name,id,face,expected] of [['T','T',3,'7fb9ed1d23'],['U','right',2,'8b20bddc05']]){
    const wire=Uint8Array.from(tiles.find(t=>t.name===id).dispatch_report);
    assert(!wire.slice(196,228).some(Boolean));
    const raw=decode(wire).lists[face];
    assert.equal(raw.length,16);
    const hex=writeNames(rename(raw)).toString(16).padStart(10,'0');
    assert.equal(hex,expected);
    if(pair[name])assert.deepEqual(pair[name],{hex,raw});
    pair[name]={hex,raw};
  }
}
// Use the checked drawing in two adjacent viewports. On a narrow screen the
// four lists appear first. The geometry stays put when the reader forgets a link.
const svg=read('../../figures/three-rows.svg');
const content=svg.slice(svg.indexOf('<rect '),svg.indexOf('</svg>'));
const left='<svg class="walk" role="img" aria-label="A walk of eight jumps. Rows 8 and 9 miss its end. Rows 9 and 10 miss its start." viewBox="0 0 593 530">'+content+'</svg>';
const right='<svg id="lists" role="img" aria-label="The first entries on both lists of tile (4,9) are 1. The bottom and top farmers each put 2 in the first position." viewBox="593 0 457 530">'+content
  .replace('<path d="M 828,226 L 828,297"','<path id="linkLine" d="M 828,226 L 828,297"')
  .replace('<text x="847" y="257"','<text id="linkWord" x="847" y="257"')+
  '<g id="lost" display="none" fill="#111111"><text x="847" y="257" font-family="Arial, sans-serif" font-size="19" font-weight="700">Forgotten</text><path d="M 819 254 l18 18 M819 272 l18 -18" stroke="#1D1D1D" stroke-width="4"/></g></svg>';
assert.equal(right.match(/id="link(?:Word|Line)"/g)?.length,2);
const ports=Array.from({length:16},(_,i)=>'<div class="port" id="p'+(i+1)+'"><small>'+(i+1)+'</small><span id="g'+(i+1)+'"></span><strong id="x'+(i+1)+'"></strong></div>').join('\n');
const code=read('read.js')+'\n'+read('controls.js')+'\nexperiment(document,'+JSON.stringify(letters)+','+JSON.stringify(pair)+');\n';
assert(!code.includes('</script>'));
const html=read('page.html').replace('<!--CHART-->',()=>left+right).replace('<!--PORTS-->',()=>ports).replace('/*CODE*/',()=>code);
if(process.argv.includes('--check'))assert.ok(html===read('index.html'),'Run node build.mjs to refresh the experiment');
else writeFileSync(url('index.html'),html);
console.log('PASS 33 letters, four readings, two lists in four captures.');
