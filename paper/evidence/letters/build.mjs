import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const here=name=>new URL(name,import.meta.url);
const read=name=>readFileSync(here(name),'utf8');
const code=['model.js','art.js','controls.js'].map(read).join('\n');
const text=read('page.html')
  .replace('/*SCRIPT*/',()=>code)
  .replace('<!--STATIC-->',()=>read('../../figures/letters.svg').trim());
if(process.argv.includes('--check')) assert.equal(text,read('index.html'));
else writeFileSync(here('index.html'),text);
console.log('Standalone experiment with both letters and both complete sweeps.');
