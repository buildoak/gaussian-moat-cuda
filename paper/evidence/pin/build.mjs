import assert from 'node:assert/strict';
import {readFileSync,writeFileSync} from 'node:fs';
const url=p=>new URL(p,import.meta.url), read=p=>readFileSync(url(p),'utf8');
const core=read('../letters/model.js')+'\n'+read('readings.js');
const landings=Function(core+'\nreturn experiment(null).path;')();
const buttons=['No pin',...landings.map(([x,y])=>'('+x+', '+y+')')]
  .map((t,i)=>'<button type="button" data-pin="'+i+'">'+t+'</button>').join('\n');
const code=core+'\n'+read('controls.js')+'\npinboard(document);\n';
assert(!code.includes('</script>'));
const html=read('page.html').replace('<!--BUTTONS-->',()=>buttons).replace('/*CODE*/',()=>code);
if(process.argv.includes('--check')) assert.ok(html===read('index.html'),'Run node build.mjs to refresh the experiment');
else writeFileSync(url('index.html'),html);
console.log('One pin, six places to put it and 34 letters to read.');
