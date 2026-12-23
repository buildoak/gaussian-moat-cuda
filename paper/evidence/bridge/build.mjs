import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {graph} from './model.mjs';
const url=p=>new URL(p,import.meta.url);
const read=p=>readFileSync(url(p),'utf8');
const source=JSON.parse(read('data.json'));
const {tables}=graph(source);
const program="'use strict';\n"+read('model.mjs').replace(/^export /gm,'')+'\n'+
  read('controls.js')+'\nexperiment(document,'+JSON.stringify(source)+');\n';
assert(!program.toLowerCase().includes('</script'));
const html=read('page.html').replace('/*PROGRAM*/',()=>program);
if(process.argv.includes('--check'))assert.ok(html===read('index.html'),'Run node build.mjs');
else writeFileSync(url('index.html'),html);
console.log('Minimum jumps',tables.map(({r,s})=>r+s+1));
