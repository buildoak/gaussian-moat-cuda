import {readFileSync,writeFileSync} from 'node:fs';
import {questions} from './questions.mjs';

const read = name => readFileSync(new URL(name,import.meta.url),'utf8');
const escape = s => s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const pad = i => String(i+1).padStart(2,'0');
const n = questions.length;
const chapter = (q,i) => `<li><a href="#${q.id}"><span>${pad(i)}</span>${escape(q.chapter)}</a></li>`;
const option = (q,i) => `<option value="${q.id}">${pad(i)}　${escape(q.chapter)}</option>`;
function page(q,i) {
  const prev = questions[i-1];
  const next = questions[(i+1)%n];
  const app = read(`../evidence/${q.dir||q.id}/index.html`);
  if(!app.includes(`moat-${q.id}-height`) || /<script\b[^>]*\bsrc\s*=|<(?:img|link)\b[^>]*(?:src|href)=["'](?!data:)/i.test(app)) {
    throw Error(`Check the offline experiment for ${q.id}`);
  }
  const svg = read(`../evidence/${q.image}`);
  if(!svg.includes('<svg')||svg.includes('<script')) throw Error(q.image);
  const img = 'data:image/svg+xml;base64,'+Buffer.from(svg).toString('base64');
  return `<section id="${q.id}" aria-labelledby="title-${q.id}">
<div class="elevator"><span class="number">Question ${pad(i)} / ${pad(n-1)}</span><span>${escape(q.where)}</span></div>
<h2 id="title-${q.id}" tabindex="-1">${escape(q.title)}</h2>
<p class="ask">${escape(q.ask)}</p>
<p class="try"><b>Try it</b> ${escape(q.try)}</p>
<figure>
<template data-name="${q.id}">${escape(app)}</template>
<div class="still"><img alt="${escape(q.alt)}" src="${img}"><figcaption>${escape(q.alt)}</figcaption></div>
</figure>
<div class="utility" hidden>
<button class="switch" type="button" aria-pressed="false">Show the drawing</button>
<button class="answer" type="button" aria-expanded="false" aria-controls="explain-${q.id}">What happened?</button>
<button class="restart" type="button">Start again</button>
</div>
<div class="pencil"><b>One for a pencil</b><p>${escape(q.pencil)}</p></div>
<div class="solution" id="explain-${q.id}"><h3>What happened?</h3><p>${escape(q.answer)}</p><p>${escape(q.hint)}</p></div>
<div class="page-turn">
${prev ? `<a href="#${prev.id}">← ${escape(prev.chapter)}</a>` : '<span></span>'}
<a href="#${next.id}">${i+1<n ? escape(next.chapter)+' →' : 'Back to the start ↑'}</a>
</div>
</section>`;
}
if(new Set(questions.map(q=>q.id)).size!==n) throw Error('Repeated question');
const name='Nine questions for an impala';
const out=`<!doctype html>
<html lang="en"><head>
<meta charset="utf-8">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src data:; script-src 'unsafe-inline'; style-src 'unsafe-inline'; frame-src 'self' about:; base-uri 'none'; form-action 'none'">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="author" content="Nick Oak">
<title>${name} · Gaussian moat</title>
<style>${read('reader.css')}</style></head>
<body><main>
<header class="mast"><div class="by">
<svg aria-hidden="true" class="mark" viewBox="-1 -2 81 36" fill="#006757">
<path d="M4 30 11 23H18L25 16H39V2H53 67L74 9" fill="none" stroke="#84aaa3" stroke-width="2"/>
<circle cx="4" cy="30" r="3"/><circle cx="11" cy="23" r="3"/><circle cx="18" cy="23" r="3"/>
<circle cx="25" cy="16" r="3"/><circle cx="39" cy="16" r="3"/><circle cx="39" cy="2" r="3"/>
<circle cx="53" cy="2" r="3"/><circle cx="67" cy="2" r="3"/><circle cx="74" cy="9" r="4" fill="#a43514"/></svg>
<h1>${name}</h1></div>
<div class="byline"><b>Nick Oak</b><br><span>Gaussian moat · TileOp</span></div></header>
<div class="grid">
<aside><nav aria-label="Questions">
<p class="desktop">You can jump from one Gaussian prime to another. How far can you get?</p>
<ul class="desktop">${questions.map(chapter).join('')}</ul>
<label class="mobile" hidden><select aria-label="Go to a question">${questions.map(option).join('')}</select></label>
<details><summary>What’s a Gaussian prime?</summary>
<p>Write a whole number on each axis. Off the axes, a point is prime when the sum of the two squares is an ordinary prime. On an axis, its distance from zero has to be a prime with remainder three on division by four.</p>
<p>We allow one exception. The impala can start at zero. When I offer it a free start near the inside of a ring, I’m changing the question.</p></details>
</nav></aside>
<div>${questions.map(page).join('\n')}</div></div>
<footer>These experiments go with <i>Independent Tile Operators for Gaussian Moat Computation</i>. The section numbers refer to the paper. All nine work offline. Print to take the drawings and answers with you.</footer>
</main><script>${read('reader.js')}</script></body></html>\n`;
const file=new URL('index.html',import.meta.url);
if(process.argv.includes('--check')) {
  if(read('index.html')!==out) throw Error('Rebuild paper/experiments/index.html');
} else writeFileSync(file,out);
console.log(`${n} experiments, ${Buffer.byteLength(out)} bytes`);
