#!/usr/bin/env node
// Inspect a finished continuous build, including the destinations in the PDF.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';

process.chdir(path.dirname(fileURLToPath(import.meta.url)));
const read = name => fs.readFileSync(name,'utf8');
const digest = name => fs.existsSync(name) ?
  crypto.createHash('sha256').update(fs.readFileSync(name)).digest('hex') : null;
const inspect = (tool,...args) => execFileSync(tool,args,{encoding:'utf8',maxBuffer:32*1024*1024});
const errors = [];
const check = (ok,msg) => { if (!ok) errors.push(msg); };
const outputs = ['reference-map.json','build-results.json','paper.pdf','paper.md','paper.tex','paper.aux','paper.toc','paper.log'];
if (!outputs.every(f => fs.existsSync(f))) {
  console.error('No complete build found. Run bash build.sh first.');
  process.exit(1);
}
const meta = JSON.parse(read('reference-map.json'));
check('build-results.json' in meta.artifacts,'The most recent assembly prepared sources only. Run bash build.sh.');
const builds = JSON.parse(read('build-results.json'));
const pdf = 'paper.pdf';
const full = builds.find(b => b.name === 'paper');
const sha256 = digest(pdf);
check(full && full.sha256 === sha256, 'The continuous PDF has changed.');
for (const [file, expected] of Object.entries({...meta.inputs,...meta.artifacts}))
  check(digest(file) === expected, 'Stale build or missing input ' + file);
for (const file of ['front.md', 'appendix-f-lean.md', 'back.md'])
  check(!fs.existsSync(file) || file in meta.inputs, 'Rebuild with ' + file);
for (const b of builds) for (const warning of b.warnings) errors.push(b.name + ' · ' + warning);
const md = read('paper.md'), tex = read('paper.tex');
const info = inspect('pdfinfo',pdf);
const urls = [...inspect('pdfinfo','-url',pdf).matchAll(/^\s*\d+\s+\S+\s+(.+)$/gm)].map(m => m[1].trim());
const pages = inspect('pdftotext','-layout',pdf,'-').trimEnd().split('\f');
const text = pages.join('\n');
const pageCount = +info.match(/^Pages:\s+(\d+)/m)?.[1];
check(pageCount === pages.length && pageCount === full?.pages, 'Page count mismatch.');
check(info.match(/^Title:\s+(.+)$/m)?.[1] === meta.title, 'Wrong title in PDF metadata.');
check(info.match(/^Author:\s+(.+)$/m)?.[1] === meta.author, 'Wrong author in PDF metadata.');
check(pages[0].replace(/\s+/g,' ').includes(meta.title) && pages[0].includes(meta.date) && pages[0].includes(meta.author),
  'Title page does not match the manuscript metadata.');
check(/^Page size:.*\(A4\)/m.test(info), 'Expected A4 sheets.');
check(/^JavaScript:\s+no$/m.test(info) && /^Encrypted:\s+no$/m.test(info), 'Unexpected PDF features.');
// The island overview is a density map on 64 by 64 blocks. Labels,
// boundary detail and the 62,635 jumps remain vector artwork.
const images = inspect('pdfimages','-list',pdf).trim().split('\n').slice(2).map(x=>x.trim().split(/\s+/));
check(!/\sno\s+(?:yes|no)\s+(?:yes|no)\s+\d+\s+\d+\s*$/m.test(inspect('pdffonts',pdf)), 'Unembedded font.');
check(!/\[\^[^\]\n]+\]|\?\?|�/.test(text),'Unresolved markers or missing glyphs in PDF.');
if (!meta.draft) check(!/\b(?:DRAFT|Draft note|Draft follow-up|REVIEW-RADIUS|TODO|FIXME)\b/.test(text),
  'Editorial marker in release text.');
const privatePath = /(?:\/(?:Users|home|private|tmp)\/|file:\/\/|\.\.\/)/i;
check(!privatePath.test([tex, md, text, ...urls].join('\n')), 'Private or absolute local path.');
for (const u of urls) check(/^(?:https?:\/\/|mailto:)/.test(u), 'Nonportable PDF link ' + u);
for (const [,u] of md.matchAll(/(?<!!)\[[^\]\n]+\]\(([^)\n]+)\)/g))
  check(/^(?:https?:\/\/|mailto:|#)/.test(u), 'Nonportable Markdown link ' + u);
for (const [,image] of tex.matchAll(/^\\includegraphics.*\{([^}]+)\}$/gm))
  check(meta.figures.some(f => f.asset === image), 'Unpacked figure ' + image);
check(!/\\(?:input|include|write18|openin|openout)\b/.test(tex), 'Non-standalone TeX input.');

// Read the destination table from the actual PDF. A typographical match in
// the table of contents alone does not establish that a jump works.
const dest = new Map([...inspect('pdfinfo','-dests',pdf).matchAll(/^\s*(\d+)\s+\[.*?\]\s+"(.+)"$/gm)]
  .map(m => [m[2],+m[1]]));
const captions = new Map();
for (const [i,p] of pages.entries()) {
  const footer = p.trimEnd().split('\n').at(-1).trim();
  const prefix = meta.draft ? 'Draft ' : '';
  check(footer.replace(/\s+/g,' ') === prefix + (i+1), 'Wrong visible folio on page ' + (i+1));
  check(dest.get('page.' + (i+1)) === i+1, 'Missing page destination ' + (i+1));
  for (const [,caption] of p.matchAll(/^\s*(Figure \d+|Table [6D]\.\d+|Worked example|Two farms|Eight jumps)\.\s/gm)) {
    check(!captions.has(caption), 'Repeated caption ' + caption);
    captions.set(caption,i+1);
  }
}
// A 5-point tolerance covers optical overhangs beyond the 23 mm text block.
const boxes = inspect('pdftotext','-bbox',pdf,'-').split('<page ').slice(1);
check(boxes.length === pageCount, 'Could not inspect all page boxes.');
for (const [i,p] of boxes.entries()) {
  for (const [,x,y,u,v] of p.matchAll(/<word xMin="([\d.-]+)" yMin="([\d.-]+)" xMax="([\d.-]+)" yMax="([\d.-]+)">/g)) {
    if (+x < 60 || +u > 535 || +y < 20 || +v > 823) {
      errors.push('Text outside the print area on page ' + (i+1));
      break;
    }
  }
}

// Parse nested TeX groups, including titles with mathematical braces.
function braces(line) {
  const fields = [];
  let depth = 0, start;
  for (let i=0; i<line.length; ++i) {
    if (line[i] === '\\' && /[{}\\]/.test(line[i+1])) { ++i; continue; }
    if (line[i] === '{' && depth++ === 0) start = i+1;
    if (line[i] === '}' && --depth === 0) fields.push(line.slice(start,i));
  }
  return fields;
}
const labels = new Map();
for (const line of read('paper.aux').split('\n').filter(l => l.startsWith('\\newlabel{tile'))) {
  const [key,fields] = braces(line);
  const [value,page,,anchor] = braces(fields);
  check(!labels.has(key),'Repeated label ' + key);
  check(dest.get(anchor) === +page,'Bad PDF destination for ' + key);
  labels.set(key,{page:+page,value,anchor});
}
for (const [,target] of tex.matchAll(/\\hyperref\[(tile[\w.:_-]+)\]/g))
  check(labels.has(target), 'Unresolved TeX jump ' + target);
const toc = read('paper.toc').split('\n').filter(l => l.startsWith('\\contentsline ')).map(l => {
  const [level,title,page,anchor] = braces(l);
  check(dest.get(anchor) === +page,'Contents destination mismatch for ' + title);
  return {level,title,page:+page,anchor};
});
const sections = new Set();
for (const h of meta.headings.filter(h => h.number)) {
  check(!sections.has(h.number),'Repeated section number ' + h.number);
  sections.add(h.number);
  const section = labels.get('tilesec:' + h.number);
  check(section && toc.some(t => t.anchor === section.anchor && t.page === section.page &&
    t.level === 'sub'.repeat(h.depth-1) + 'section'), 'Missing contents entry ' + h.number);
}
for (const id of '1234567ABCDE' + ('appendix-f-lean.md' in meta.inputs ? 'F' : ''))
  check(sections.has(id), 'Missing section ' + id);
for (const key of ['tilecontents','tileindex','tileindexnext']) check(labels.has(key), 'Missing index destination ' + key);
check(dest.get('navigation.1') === labels.get('tilecontents')?.page &&
  dest.get('figurelist.1') === labels.get('tileindex')?.page,'Missing navigation bookmarks.');
const contentsPage = labels.get('tilecontents')?.page, figurePage = labels.get('tileindex')?.page;
check(figurePage === contentsPage + 2 && pages[contentsPage-1].includes('7.5.') &&
  pages[contentsPage].includes('Appendices and end matter') &&
  labels.get('tileindexnext')?.page === figurePage + 1 &&
  dest.get('experimentlist.2') === figurePage + 1 &&
  labels.get('tilesec:1')?.page === figurePage + 2 &&
  pages[figurePage-1].includes('Worked example') && pages[figurePage-1].includes('Two farms') &&
  pages[figurePage].includes('Eight jumps') &&
  pages[figurePage].includes('Implementation, checks and proofs'),
  'Check for a split index or orphaned entries.');

const fixed = JSON.parse(read('figure-ids.json'));
const examples = JSON.parse(read('examples.json'));
check(Object.keys(examples).length === 3 && meta.figures.filter(f => !f.number).length === 3,
  'Expected three unnumbered examples.');
const figures = meta.figures.map(f => {
  const basename = path.basename(f.master);
  const example = examples[basename];
  const key = f.number ? 'tilefig:' + f.number : example?.id;
  const label = labels.get(key);
  const caption = f.number ? 'Figure ' + f.number : example?.caption;
  check(f.number ? fixed[basename] === f.number : example && tex.includes('\\pageref*{' + key + '}'),
    'Figure identity mismatch for ' + f.master);
  check(digest(f.asset) === f.sha256, 'Figure PDF changed for ' + caption);
  check(label && (!f.number || +label.value === f.number) && captions.get(caption) === label.page,
    'Caption or printed number mismatch for ' + caption);
  check(f.minLabelPt >= 8, 'Small labels in ' + caption);
  if (f.number) check(tex.includes('\\figrow{' + f.number + '}{' + f.label + '}'),'Missing figure index entry ' + f.number);
  return {...f,page:label?.page};
}).sort((a,b) => (a.number || Infinity)-(b.number || Infinity));
const island = figures.find(f => path.basename(f.master) === 'island.svg');
check(island && images.length === 1 && +images[0][0] === island.page &&
  images[0].slice(2,8).join(' ') === 'image 1689 1788 rgb 3 8' &&
  Math.min(+images[0][12],+images[0][13]) >= 570, 'Check the single island coverage map.');
const ids = new Set(figures.map(f => f.number).filter(Boolean));
check(ids.size === 70 && [...ids].every(n => n>=1 && n<=70), 'Expected Figures 1–70.');
const numbered = figures.filter(f => f.number);
check(new Set(numbered.map(f => f.label)).size === numbered.length,
  'Two drawings share a title in the figure index.');
check(numbered.every((f,i) => i === 0 || f.page >= numbered[i-1].page),
  'Figures out of page order.');
check(labels.get('tilefig:11')?.page === labels.get('tilefig:12')?.page,
  'Figures 11 and 12 belong on one page.');
const footnotes = meta.footnotes.flatMap(f => f.definitions.map((id,i) => {
  const target = 'tilefn:' + f.module + '-' + i;
  const label = labels.get(target);
  const calls = f.references.filter(r => r === id).length;
  check(calls && label && tex.split('\\ref{' + target + '}').length === calls, 'Footnote mismatch ' + target);
  return {module:f.module,id,calls,number:+label?.value,page:label?.page};
})).sort((a,b) => a.number - b.number);
check(footnotes.every((f,i) => f.number === i+1) && footnotes.length === [...tex.matchAll(/\\footnote\{/g)].length,
  'Unexpected footnote numbering or repeated definitions.');

const tables = [...md.matchAll(/^\*Table ([6D]\.\d+)\.\s/gm)].map(m => m[1]);
for (const n of ['6.1','6.2','6.3','D.1','D.2']) {
  const label = labels.get('tiletab:' + n);
  check(tables.filter(t => t === n).length === 1 && label && label.page === captions.get('Table ' + n),
    'Caption mismatch for Table ' + n);
}
const results = new Map([...md.matchAll(/^\*\*(Lemma|Theorem|Proposition|Corollary) (4\.\d+)\b/gm)]
  .map(m => [m[2],m[1]]));
const equations = [...md.matchAll(/\\tag\{(4\.\d+)\}/g)].map(m => m[1]);
for (let i=1; i<=15; ++i) {
  const n = '4.' + i;
  check(results.has(n) && labels.has('tileres:' + n),'Missing result ' + n);
  if (i<=11) check(equations.filter(x => x===n).length===1 && labels.has('tileeq:' + n),
    'Repeated or missing equation ' + n);
}
// Locators inside external citations refer to the source being cited.
const prose = md.replace(/^\[\^[^\]]+\]:.*$/gm,'').replace(/\[[^\]\n]+\]\(https?:[^)\n]+\)/g,'');
for (const [,n] of prose.matchAll(/(?:§{1,2}\s*|\bSections? |\bAppend(?:ix|ices) )([1-7A-F](?:\.\d+)*)\b/g))
  check(sections.has(n),'Unknown section ' + n);
for (const [,n] of prose.matchAll(/\bFigures? (\d+)\b/g)) check(ids.has(+n),'Unknown figure ' + n);
for (const [,n] of prose.matchAll(/\bTables? ([6D]\.\d+)/g)) check(tables.includes(n),'Unknown table ' + n);
for (const [,n] of prose.matchAll(/\((4\.\d+)\)/g)) check(equations.includes(n),'Unknown equation ' + n);
for (const [,kind,n] of prose.matchAll(/\b(Lemma|Theorem|Proposition|Corollary)s? (4\.\d+)\b/g))
  check(results.get(n) === kind,'Wrong reference to ' + kind + ' ' + n);

const summary = {pages:pageCount, numberedFigures:ids.size, workedExamples:figures.length-ids.size,
  minLabelPt:Math.min(...figures.map(f => f.minLabelPt)), destinations:dest.size,
  externalURLs:new Set(urls).size, sections:sections.size, tables:tables.length,
  mathematicalResults:results.size,equations:equations.length,footnotes:footnotes.length};
const report = {title:meta.title,draft:meta.draft,sha256,summary,toc,figures,footnotes,
  results:Object.fromEntries(results),equations,tables,destinations:Object.fromEntries(labels),errors};
fs.writeFileSync('assembly-audit.json',JSON.stringify(report,null,2)+'\n');
const top = toc.filter(t => t.level === 'section');
const map = ['# Page and reference map','',meta.title + ' · ' + pageCount + ' pages','',
  '| Section | First page |','|---|---:|',...top.map(t => '| '+t.title+' | '+t.page+' |'),'',
  '| Figure | Title | Page |','|---:|---|---:|',
  ...figures.map(f => '| '+(f.number || 'Example')+' | '+f.label+' | '+f.page+' |'),'',
  '| Table | Page |','|---|---:|',...tables.map(n => '| '+n+' | '+captions.get('Table '+n)+' |'),''];
fs.writeFileSync('page-map.md',map.join('\n'));
if (errors.length) {
  console.error(errors.length + ' assembly errors\n' + errors.slice(0,30).join('\n'));
  process.exitCode = 1;
} else {
  console.log('Checked ' + pageCount + ' pages, ' + dest.size + ' destinations, ' +
    figures.length + ' figures, ' + results.size + ' results, ' + equations.length +
    ' equations and ' + footnotes.length + ' footnotes.');
}
