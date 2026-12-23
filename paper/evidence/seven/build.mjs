import {readFileSync, writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const url=p=>new URL(p,import.meta.url);
const read=p=>readFileSync(url(p),'utf8');
const rows=JSON.parse(read('windows.json'));
const code=read('controls.js')+'\npencil(document,'+JSON.stringify(rows)+');\n';
assert(!code.includes('</script>'));
const steps=rows.map(row=>'<button type="button" data-jump="'+row.jump+'">'+row.jump.toLocaleString('en-US')+'</button>').join('\n');
const lattice=[];
let n=0;
for(let y=6;y>=-6;y--)for(let x=-6;x<=6;x++){
  if(!x&&!y)lattice.push('<b id="centre"></b>');
  else if(x*x+y*y>36)lattice.push('<i></i>');
  else{
    for(const row of rows)assert.deepEqual(row.cells[n].slice(0,2),[x,y]);
    lattice.push('<button type="button" data-pos="'+n+'"></button>');
    n++;
  }
}
assert.equal(n,112);
const fig=readFileSync(url('../../figures/seven.svg')).toString('base64');
const html=read('page.html').replace('<!--TURNS-->',()=>steps).replace('<!--LATTICE-->',()=>lattice.join('\n')).replace('base64,FIGURE',()=> 'base64,'+fig).replace('/*CODE*/',()=>code);
if(process.argv.includes('--check')) assert.ok(html===read('index.html'),'Run node build.mjs to refresh the experiment');
else writeFileSync(url('index.html'),html);
console.log('Seven changes of side. 112 choices at each landing.');
