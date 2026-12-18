// Rebuild the figures away from the checked-in artwork. No npm dependencies.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {gunzipSync} from 'node:zlib';

const here = fileURLToPath(new URL('.', import.meta.url));
const src = name => path.join(here, name);
const args = process.argv.slice(2);
assert(args.length === 0 || args.length === 1 && args[0] === '--write',
       'Usage: node replay.mjs [--write]');
const write = args.length !== 0;
const ids = JSON.parse(fs.readFileSync(src('../main-appendix/figure-ids.json')));
for (const [,n,name] of fs.readFileSync(src('README.md'),'utf8').matchAll(/\[(\d+)\]\(([\w-]+\.svg)\)/g)) {
  assert.equal(+n,ids[name],'Number in the drawing guide for '+name);
}
const examples = JSON.parse(fs.readFileSync(src('../main-appendix/examples.json')));
const wanted = [...Object.keys(ids),...Object.keys(examples)].sort();
const scripts = fs.readdirSync(here).filter(f => /^build(?:-.*)?\.mjs$/.test(f)).sort();
const names = dir => fs.readdirSync(dir).filter(f => f.endsWith('.svg')).sort();
const hash = data => createHash('sha256').update(data).digest('hex');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(),'tileop-plates-'));
const target = path.join(tmp, 'paper', 'figures');

try {
  fs.mkdirSync(target,{recursive:true});
  for (const file of fs.readdirSync(here).filter(f => f.endsWith('.mjs') || f === 'fixtures')) {
    fs.cpSync(src(file),path.join(target,file),{recursive:true});
  }
  for (const link of ['../evidence','../../verification','../../tiles-maxxing','../../formal']) {
    fs.symlinkSync(src(link),path.join(target,link),'dir');
  }
  const digest = '7eb6325923b75da11f741035675e2e62e7665e014e03aba7bd8ef1465bc16389';
  const contents = gunzipSync(fs.readFileSync(src('../evidence/release/measurements/'+digest+'.path.gz')));
  assert.equal(hash(contents),digest);
  const walk = path.join(tmp,'walk.json');
  fs.writeFileSync(walk,contents);
  for (const file of [...scripts,'check-last-jump.mjs']) {
    const params = file === 'check-last-jump.mjs' ? [walk] : [];
    execFileSync(process.execPath,[file,...params],{cwd:target,stdio:['ignore','pipe','inherit'],maxBuffer:16*1024**2});
    console.log('PASS',file);
  }
  assert.deepEqual(names(target),wanted);
  const changed = [];
  for (const file of wanted) {
    const data = fs.readFileSync(path.join(target,file));
    if (!fs.existsSync(src(file)) || !fs.readFileSync(src(file)).equals(data)) {
      changed.push(file);
      if (write) fs.writeFileSync(src(file),data);
    }
  }
  if (write && changed.length) console.log('Changed',changed.join(', '));
  else assert.deepEqual(changed,[],'Rebuilt figures differ: '+changed.join(', '));
  assert.deepEqual(names(here),wanted);
  console.log(wanted.length,'SVGs, including the independent check of the last jump.');
} finally {
  fs.rmSync(tmp,{recursive:true,force:true});
}
