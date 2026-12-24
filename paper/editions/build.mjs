#!/usr/bin/env node
// This is an offline build. Install Pandoc 3, librsvg, XeLaTeX or Tectonic (with its
// TeX bundle cached), Poppler and zip/unzip before running ./build.sh.
import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';
import {assemble,editions,checksums,files,hash,json,need,read} from './assembly.mjs';
import {layout} from './layout.mjs';
import {audit} from './check-assembly.mjs';

process.chdir(fileURLToPath(new URL('.', import.meta.url)));
const args = process.argv.slice(2);
const help = 'Usage: ./build.sh [--check] [--xelatex] [--offline] [--source-zip]\n' +
  'Build the PDF and standalone source archive offline, or check the existing builds.';
if (args.includes('--help')) { console.log(help); process.exit(0); }
need(args.every(a => ['--check','--xelatex','--offline','--source-zip'].includes(a)),help);
const checkOnly = args.includes('--check');
const epoch = Date.parse('2026-12-23T00:00:00Z') / 1000;
const env = {...process.env,TZ:'UTC',SOURCE_DATE_EPOCH:String(epoch)};
function run(tool,args,opts={}) {
  const result = spawnSync(tool,args,{env,encoding:'utf8',maxBuffer:64*1024*1024,...opts});
  const log = (result.stdout || '') + (result.stderr || '');
  if (result.error || result.status !== 0) throw new Error(tool + ' failed\n' + (result.error || log));
  return result;
}

function archive(dir,entries) {
  const name = 'paper-source.zip';
  if (!checkOnly) {
    // A fresh archive cannot pick up deleted drawings or old build products.
    const temp = '.paper-source.zip';
    fs.rmSync(dir + temp,{force:true});
    for (const file of entries) fs.utimesSync(dir + file, epoch, epoch);
    run('zip',['-q','-X',temp,...entries],{cwd:dir});
    fs.renameSync(dir + temp,dir + name);
  }
  run('unzip',['-tq',name],{cwd:dir});
  const listed = run('unzip',['-Z1',name],{cwd:dir}).stdout.trim().split('\n');
  need(listed.join() === entries.join(),'Unexpected archive entries in ' + dir + name);
  for (const item of entries) {
    const bytes = run('unzip',['-p', name, item],{cwd:dir,encoding:null}).stdout;
    need(bytes.equals(fs.readFileSync(dir+item)), 'Archive differs from the prepared file ' + item);
  }
}

function build(paper,inputs) {
  const dir = 'out/' + paper.edition + '/';
  const write = (file,data) => fs.writeFileSync(dir + file,data);
  const inspect = (tool,...argv) => run(tool,argv,{cwd:dir}).stdout;
  const get = file => read(dir + file);
  const graphics = [...paper.figures, {file: 'btw-research.svg', asset: 'assets/btw-research.pdf'}];
  const assets = graphics.map(f => f.asset).sort();
  if (!checkOnly) {
    fs.mkdirSync(dir + 'assets',{recursive:true});
    write('paper.md',paper.text);
    const fmt = run('rsvg-convert',['--help']).stdout.includes('pdf1.5') ? 'pdf1.5' : 'pdf';
    for (const f of graphics) {
      const svg = f.file === 'btw-research.svg' ? f.file : '../figures/' + f.file;
      const rendered = run('rsvg-convert',['--format='+fmt,'--output='+dir+f.asset,svg]);
      need(!rendered.stderr.trim(), svg + ' ' + rendered.stderr);
    }
    const converted = run('pandoc',['--from=markdown+tex_math_dollars+footnotes','--to=latex',
      '--wrap=none','--syntax-highlighting=none'],{cwd:dir,input:paper.text});
    need(!converted.stderr.trim(), converted.stderr);
    write('paper.tex', layout(paper,converted.stdout));
    if (args.includes('--xelatex')) {
      // Avoid stale cross-references when changing order or TeX engines.
      for (const suffix of ['aux','out','toc']) fs.rmSync(dir+'paper.'+suffix,{force:true});
      let log = '';
      for (let n=1; n<=5; ++n) {
        const result = run('xelatex',['-interaction=nonstopmode','-halt-on-error',
          '-file-line-error','-no-shell-escape','paper.tex'],{cwd:dir});
        log = result.stdout + result.stderr;
        if (n >= 2 && !/Rerun to|[Ll]abel\(s\) may have changed|Please rerun|Rerun LaTeX/.test(get('paper.log'))) break;
        need(n < 5,'Unstable XeLaTeX references in '+dir);
      }
      write('build.log',log);
    } else {
      const built = run('tectonic',['--untrusted','--only-cached','--keep-logs','--keep-intermediates','paper.tex'],{cwd:dir});
      write('build.log',built.stdout + built.stderr);
    }
  }
  need(get('paper.md') === paper.text, 'Stale build in ' + dir);
  const report = audit(paper,inspect,get);
  const submission = ['00README.json'];
  if (submission.length) {
    // Explicit engine selection avoids defaulting to pdfLaTeX on upload.
    const settings = json({spec_version:1, process:{compiler:'xelatex'},
      sources:[{filename:'paper.tex',usage:'toplevel'}],texlive_version:2025});
    if (!checkOnly) write('00README.json',settings);
    need(get('00README.json') === settings, 'Unexpected submission instructions.');
  }
  archive(dir,['paper.tex',...submission,...assets]);
  const artifacts = ['paper.md','paper.tex','paper.pdf','paper.aux','paper.log','build.log','paper-source.zip',...submission,...assets];
  report.inputs = inputs;
  report.artifacts = Object.fromEntries(artifacts.map(file => [file,hash(dir + file)]));
  const map = {edition:paper.edition,pages:report.summary.pages,headings:report.headings,
    placements:report.placements,figures:report.figures,tables:report.tables};
  for (const [name,data] of [['page-map.json',map],['assembly-audit.json',report]]) {
    if (checkOnly) need(get(name) === json(data),'Stale audit or altered input in ' + dir + name);
    else write(name,json(data));
  }
  const {pages,destinations,numberedFigures,workedExamples,footnotes} = report.summary;
  console.log(dir + 'paper.pdf · ' + pages + ' pages · ' + destinations + ' destinations · ' +
    numberedFigures + ' figures · ' + workedExamples + ' examples · ' + footnotes + ' footnotes');
  console.log(dir + 'paper-source.zip · SHA-256 ' + report.artifacts['paper-source.zip']);
}
const inputs = checksums(files);
const papers = editions.map(assemble);

for (const paper of papers) build(paper,inputs);
need(json(inputs) === json(checksums(files)),'Source changed during build. Rebuild the paper.');
