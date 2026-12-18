#!/usr/bin/env node
// Build the continuous paper from the manuscript modules and the SVG masters.
// No package manager, networked templates, archived drafts or previous PDFs.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';

process.chdir(path.dirname(fileURLToPath(import.meta.url)));
const title = 'Independent Tile Operators for Gaussian Moat Computation';
const author = 'Nick Oak';
const date = '18 December 2026';
const epoch = Date.parse('2026-12-18T00:00:00Z') / 1000;
const env = {...process.env, TZ: 'UTC', SOURCE_DATE_EPOCH: String(epoch)};
const args = process.argv.slice(2);
const only = args.find(a => a.startsWith('--only='))?.slice(7).split(',');
const prepare = args.includes('--prepare-only');
const draft = args.includes('--draft');
const pack = args.includes('--source-zip');
const usage = 'bash build.sh --check\nbash build.sh [--modules | --only=01-problem,02-related-work] [--prepare-only] [--draft] [--source-zip] [--offline]';
function need(ok, reason) { if (!ok) throw new Error(reason); }
if (args.length === 1 && args[0] === '--check') {
  const status = spawnSync(process.execPath,['check-assembly.mjs'],{stdio:'inherit'});
  process.exit(status.status ?? 1);
}
for (const arg of args) {
  if (arg === '--help') { console.log(usage); process.exit(0); }
  need(['--modules', '--prepare-only', '--source-zip', '--offline', '--draft'].includes(arg)
    || arg.startsWith('--only='), usage);
}
need(!pack || !(only || draft || prepare), 'Package a complete, non-draft build only.');
const required = ['01-problem', '02-related-work', '03-algorithm', '04-correctness',
  '05-campaign-methodology', '06-results-performance', '07-further-work',
  'appendix-a-cuda', 'appendix-b-composition-execution', 'appendix-c-verification',
  'appendix-d-additional-results', 'appendix-e-proof-details'];
const order = ['front', ...required, 'appendix-f-lean', 'back'];
const selected = order.filter(n => only ? only.includes(n) :
  required.includes(n) || fs.existsSync(n + '.md'));
need(!only || (selected.length && selected.length === only.length), 'Unknown or repeated module.');
const read = name => fs.readFileSync(name, 'utf8');
const write = (name, data) => fs.writeFileSync(name, data);
const json = value => JSON.stringify(value, null, 2) + '\n';
const hash = name => crypto.createHash('sha256').update(fs.readFileSync(name)).digest('hex');
function run(command, args) {
  const r = spawnSync(command, args, {env, encoding:'utf8', maxBuffer: 30 * 1024 * 1024});
  if (r.error || r.status !== 0) throw new Error(command + ' failed\n' + (r.error || r.stderr || r.stdout));
  return r;
}
for (const name of ['assets', 'generated']) fs.mkdirSync(name, {recursive:true});

// Store each number with its example so that individual modules retain the full paper numbering.
const examples = JSON.parse(read('examples.json'));
const ids = JSON.parse(read('figure-ids.json'));
need(Object.values(ids).sort((a,b) => a-b).join() === Array.from({length:70}, (_,i) => i+1).join(),
  'Use exactly one figure master per number from 1 to 70.');
const protectedFiles = ['build.mjs', 'build.sh', 'check-assembly.mjs', 'figure-ids.json', 'examples.json',
  ...selected.map(n => n + '.md'), ...[...Object.keys(ids),...Object.keys(examples)].map(n => '../figures/' + n)];
const inputs = Object.fromEntries(protectedFiles.map(f => [f,hash(f)]));
const svgFormat = run('rsvg-convert',['--help']).stdout.includes('pdf1.5') ? 'pdf1.5' : 'pdf';
const all = new Set();
const figures = [], headings = [], footnotes = [];
function prepareFigure(line, name) {
  const found = line.match(/\]\(\.\.\/figures\/([a-zA-Z0-9-]+\.svg)\)\{width=([0-9.]+)%\}\s*$/);
  need(found, 'Expected ../figures/<name>.svg and a percent width in ' + name);
  const [, filename, percent] = found;
  const number = examples[filename] ? null : ids[filename];
  need(number !== undefined && !all.has(number ?? filename), 'Unmapped or repeated figure ' + filename);
  all.add(number ?? filename);
  const master = '../figures/' + filename;
  const asset = 'assets/' + filename.replace(/\.svg$/, '.pdf');
  const svg = read(master);
  const label = svg.match(/<title\b[^>]*>([^<]+)<\/title>/)?.[1];
  need(label && /^[A-Za-z0-9,. \u2013-]+\??$/.test(label), 'Check SVG title for ' + filename);
  const width = Number(svg.match(/viewBox="0 0 ([0-9.]+) /)?.[1]);
  const labels = [...svg.matchAll(/font-size="([0-9.]+)"/g)].map(m => Number(m[1]));
  const minPt = Math.min(...labels) * 164 * Number(percent) * 72 / (100 * width * 25.4);
  need(labels.length && minPt >= 8 && +percent <= 100, 'Check label scale for ' + filename);
  // Keep vector drawings on the PDF 1.5 profile used by xdvipdfmx.
  const rendered = run('rsvg-convert', ['--format='+svgFormat, '--output='+asset, master]);
  need(!rendered.stderr.trim(), filename + ': ' + rendered.stderr);
  figures.push({number, module:name, master, asset, label, minLabelPt:+minPt.toFixed(2), sha256:hash(asset)});
  // A blank line also separates the counter from a preceding display equation.
  const counter = number === null ? '' : '\n\\setcounter{figure}{' + (number-1) + '}\n\n';
  return counter + line.replace(master, asset);
}
function moduleSource(name) {
  let text = read(name + '.md').replace(/\r\n/g, '\n')
    .replace(/^---\n[\s\S]*?\n---\n/, '').replace(/<!--[\s\S]*?-->/g,'')
    .replace(/^[ \t]*\\setcounter\{figure\}\{\d+\}[ \t]*$/gm, '').trim();
  // Earlier module PDFs inserted hard breaks here. Keep the two teaching
  // figures together, but let the next lesson follow without an empty page.
  if (name === '01-problem') text = text.replace(/^\\setlength\{\\(?:parskip|intextsep)\}.*$/gm,'');
  if (name === '03-algorithm') text = text.replace(/\\clearpage\s*\n(?=### 3\.2\.1\.)/, '');
  const definitions = [...text.matchAll(/^\[\^([^\]]+)\]:/gm)].map(m => m[1]);
  const references = [...text.matchAll(/\[\^([^\]]+)\](?!:)/g)].map(m => m[1]);
  need(new Set(definitions).size === definitions.length &&
    references.every(id => definitions.includes(id)) && definitions.every(id => references.includes(id)),
    name + ' has missing, unused, or repeated footnotes.');
  footnotes.push({module:name, definitions, references});
  // A repeated citation uses its first footnote number, never a second
  // copy of the same paragraph, even across a page break.
  const seen = new Set();
  text = text.replace(/\[\^([^\]]+)\](:?)/g, (_, id, colon) => {
    const key = name + '-' + id;
    const marker = '[^' + key + ']';
    const target = 'tilefn:' + name + '-' + definitions.indexOf(id);
    if (colon) return marker + ': \\label{' + target + '}';
    if (seen.has(id)) return '\\textsuperscript{\\ref{' + target + '}}';
    seen.add(id);
    return marker;
  });
  text = text.replace(/^(\\renewcommand\{\\arraystretch\})\{1\.18\}/gm, '$1{1.08}');
  if (draft) text = text.replace(/\[([^\]\n]+)\]\(\.\.\/(?!figures\/)[^)]+\)/g, '$1');
  need(!/(?:\/(?:Users|home|private|tmp)\/|file:\/\/|\.\.\/(?!figures\/))/.test(text),
    name + ' contains a private or nonportable reference.');
  need(draft || !/\b(?:DRAFT awaiting|Draft note|Draft follow-up|REVIEW-RADIUS|author.review draft)\b/i.test(text),
    name + ' needs editorial review. Use --draft for a local proof.');
  return text.split('\n').map(line => {
    if (line.startsWith('![')) return prepareFigure(line,name);
    const h = line.match(/^(#{1,6}) (.*)$/);
    if (h) {
      const label = h[2].replace(/\s+\{[^}]*\}$/, '');
      const number = label.match(/^(?:Appendix )?([1-7A-F](?:\.\d+)*)\.\s/)?.[1];
      headings.push({module:name,depth:h[1].length,title:label, number});
    }
    return line;
  }).join('\n');
}
const sources = selected.map(name => ({name, body:moduleSource(name)}));
if (!only) need([...Object.values(ids),...Object.keys(examples)].every(n => all.has(n)),
  'All 70 figures and three examples must be present.');

// LaTeX supplied to Pandoc is embedded verbatim in paper.tex. Only the usual
// TeX distribution fonts are needed in the standalone source archive.
const preamble = String.raw`\usepackage{booktabs,array,float,caption,needspace,titlesec,fancyhdr}
\floatplacement{figure}{H}
\definecolor{ink}{HTML}{172F40}
\definecolor{sea}{HTML}{09695F}
\definecolor{mute}{HTML}{486273}
\definecolor{ruleblue}{HTML}{ACC2CC}
\definecolor{reference}{HTML}{205992}
\captionsetup{font=small,labelfont={bf,color=sea},labelsep=period,justification=justified,singlelinecheck=false,skip=6pt}
\setlength{\parskip}{3pt plus 1pt minus .5pt}
\setlength{\parindent}{0pt}
\setlength{\intextsep}{7pt plus 2pt minus 2pt}
\clubpenalty=10000
\widowpenalty=10000
\displaywidowpenalty=10000
\emergencystretch=3em
\raggedbottom
\setcounter{tocdepth}{2}
\geometry{headheight=15pt,headsep=12pt,footskip=29pt}
\ifPDFTeX\else\setmonofont[Scale=.92,BoldFont=lmmonolt10-bold.otf]{lmmono10-regular.otf}\fi
\titleformat{\section}{\color{ink}\fontsize{18pt}{22pt}\selectfont\bfseries\raggedright}{}{0pt}{}
\titleformat{\subsection}{\color{ink}\fontsize{14pt}{17pt}\selectfont\bfseries\raggedright}{}{0pt}{}
\titleformat{\subsubsection}{\color{sea}\large\bfseries\raggedright}{}{0pt}{}
\titlespacing*{\section}{0pt}{22pt}{11pt}
\titlespacing*{\subsection}{0pt}{15pt plus 3pt minus 2pt}{6pt}
\titlespacing*{\subsubsection}{0pt}{11pt plus 2pt minus 2pt}{5pt}
\newcommand{\folio}[1]{\textcolor{mute}{\footnotesize #1}}
\pagestyle{fancy}
\fancyhf{}
\fancyhead[L]{\folio{\nouppercase{\rightmark}}}
\fancyfoot[C]{\small\thepage}
\renewcommand{\headrule}{{\color{ruleblue}\hrule height .35pt width \headwidth\vskip-.35pt}}
\newcommand{\paperheading}[1]{\markright{#1}}
\fancypagestyle{indices}{\fancyhead[L]{\folio{${title}}}}
\renewcommand{\maketitle}{%
  \thispagestyle{plain}
  \vspace*{11mm}%
  {\color{ink}\fontsize{26pt}{31pt}\selectfont\bfseries
   Independent Tile Operators\\for Gaussian Moat Computation\par}
  \vspace{7mm}
  {\large\textbf{${author}}\hfill\textcolor{mute}{${date}}\par}
  {\color{sea}\rule{\linewidth}{.8pt}\par}
  \vspace{7mm}}
\newcommand{\figrow}[2]{%
  \noindent\hyperref[tilefig:#1]{\makebox[2.5em][l]{\color{sea}\textbf{#1}}#2\enskip
  \dotfill\enskip\pageref*{tilefig:#1}}\par}
\newcommand{\figgroup}[1]{\vspace{4pt}\textbf{\textcolor{ink}{#1}}\par}
\newcommand{\appendixcontents}{\clearpage\thispagestyle{indices}\section*{${selected.includes('back') ? 'Appendices and end matter' : 'Appendices'}}}
\AtBeginDocument{\hypersetup{linktoc=all,linkcolor=ink,urlcolor=reference,citecolor=reference,
  pdfsubject={Connectivity of annular Gaussian prime graphs},
  pdfkeywords={Gaussian primes, bounded steps, TileOp, CUDA}}}
`;

function figureIndex() {
  const groups = new Map([
    [ids['01-prime-plane.svg'], 'The problem and previous methods'],
    [ids['module3-annulus-question.svg'], 'Tile operators'],
    [ids['module33-grid.svg'], 'Grid, composition and correctness'],
    [ids['module6-k36-neighborhood.svg'], 'The May experiments and what became of them'],
    [ids['last-metre.svg'], 'Finishes, choices and detours'],
    [ids['module324-packing.svg'], 'Implementation, checks and proofs']
  ]);
  const design = [], experiments = [];
  const start = ids['last-metre.svg'];
  const worked = figures.filter(f => f.number === null);
  for (const f of figures.filter(f => f.number).sort((a,b) => a.number-b.number)) {
    const rows = f.number < start ? design : experiments;
    if (groups.has(f.number)) rows.push('\\figgroup{' + groups.get(f.number) + '}');
    rows.push('\\figrow{' + f.number + '}{' + f.label + '}');
    for (const w of worked) {
      const {after,id,caption} = examples[path.basename(w.master)];
      if (f.number === after) rows.push(String.raw`
\hyperref[${id}]{\textbf{\textcolor{sea}{${caption}}}\enskip ${w.label}\enskip\dotfill\enskip\pageref*{${id}}}\par`);
    }
  }
  function sample(name,question,width='') {
    const f = figures.find(x => path.basename(x.master) === name);
    return f ? String.raw`\vspace{6pt}
\noindent\makebox[\linewidth][c]{\hyperref[tilefig:${f.number}]{\includegraphics[width=${width}\linewidth]{${f.asset}}}}\par
\vspace{3pt}\noindent\hyperref[tilefig:${f.number}]{\textcolor{sea}{\textbf{${f.number}}}\enskip\emph{${question}}}\par
\vspace{5pt}` : '';
  }
  return String.raw`\clearpage
\thispagestyle{indices}
\phantomsection\label{tileindex}\pdfbookmark[1]{Figures}{figurelist}
\section*{Figures. From a dot to a walk}
\begingroup
\small
\setlength{\parskip}{.15pt}
\addtolength{\baselineskip}{-.15pt}
${sample('module32-intuition.svg','If you had to throw away the picture, what would you write down?')}
${design.join('\n')}
\vspace{8pt}
\noindent\hyperref[tileindexnext]{\textcolor{sea}{Experiments, implementation and proofs on the next page}}\par
\endgroup
\clearpage
\thispagestyle{indices}
\phantomsection\label{tileindexnext}\pdfbookmark[2]{Experiments, implementation and proofs}{experimentlist}
\section*{Figures. What happened when we ran it}
\begingroup
\small
\setlength{\parskip}{0pt}
\addtolength{\baselineskip}{-.32pt}
${sample('twice.svg','Can you correct two walks by moving the same dot?','.70')}
${experiments.join('\n')}
\endgroup`;
}
function assemble() {
  const intro = sources.find(m => m.name === 'front')?.body;
  const sections = [];
  if (intro) sections.push(intro.replace(/^# /m, '\\clearpage\n\n# '));
  sections.push('\\clearpage');
  sections.push(String.raw`\thispagestyle{indices}
\phantomsection\label{tilecontents}\pdfbookmark[1]{Contents}{navigation}
\begingroup
\setlength{\parskip}{.3pt}
\renewcommand{\baselinestretch}{.885}\small
\tableofcontents
\endgroup`, figureIndex());
  for (const {name, body} of sources) {
    if (name === 'front') continue;
    // Allow a short end to one chapter to share a sheet with the next.
    // Every appendix can still be opened at the top of its first page.
    sections.push(/^0[2-47]-/.test(name) ? '\\Needspace{.60\\textheight}' : '\\clearpage');
    if (name === 'appendix-a-cuda') sections.push('\\addtocontents{toc}{\\protect\\appendixcontents}');
    sections.push(body);
  }
  return sections.join('\n\n') + '\n';
}
const draftMark = String.raw`
\newcommand{\draftfolio}{\small\textcolor{mute}{Draft}\quad\thepage}
\fancyfoot[C]{\draftfolio}
\fancypagestyle{plain}{\fancyhf{}\fancyfoot[C]{\draftfolio}\renewcommand{\headrule}{}}
`;
const navigation = String.raw`\fancyhead[R]{\footnotesize
  \hyperref[tilecontents]{\textcolor{sea}{Contents}}\hspace{1.4em}
  \hyperref[tileindex]{\textcolor{sea}{Figures}}}`;
const numbered = new Map(headings.filter(h => h.number).map(h => [h.number, h.title]));
const theorem = /^(?:Lemma|Theorem|Corollary|Proposition) (4\.\d+)\b/;
function references(line) {
  if (/^(?:\\(?!textbf\{|emph\{)|[#!|*]|\s*$)/.test(line) || /\\(?:href|footnote|url)\b/.test(line)) return line;
  return line.replace(/\\\(.+?\\\)|\\texttt\{.*?\}|\b(?:Figure|Table|Lemma|Proposition|Theorem|Corollary|Section|Appendix) [0-9A-F][\d.]*(?<!\.)\b|§§[1-7A-F](?:\.\d+)*--[1-7A-F](?:\.\d+)*|§[1-7A-F](?:\.\d+)*|\(4\.\d+\)/g, token => {
    if (token.startsWith('\\')) return token;
    if (token.startsWith('§§')) {
      const [a,b] = token.slice(2).split('--');
      return numbered.has(a) && numbered.has(b)
        ? '\\hyperref[tilesec:' + a + ']{§§' + a + '}--\\hyperref[tilesec:' + b + ']{' + b + '}'
        : token;
    }
    const n = token.replace(/^(?:[a-zA-Z]+ |§|\()|\)$/g, '');
    const ref = token.startsWith('Figure ') && all.has(+n) ? 'tilefig'
      : token.startsWith('Table ') && /^(?:6\.[123]|D\.[12])$/.test(n) ? 'tiletab'
      : theorem.test(token) ? 'tileres'
      : token.startsWith('(') ? 'tileeq'
      : /^(Section |Appendix |§)/.test(token) && numbered.has(n) ? 'tilesec' : null;
    return ref ? '\\hyperref[' + ref + ':' + n + ']{' + token.replace(' ','~') + '}' : token;
  });
}
function layout(tex, full) {
  // Add destinations after Pandoc has finished parsing formulas and captions.
  let n, inBody = false, example;
  return tex.split('\n').map((line,i,lines) => {
    if (line === '\\begin{document}') inBody = true;
    if (!inBody) return line;
    const counter = line.match(/^\\setcounter\{figure\}\{(\d+)\}$/);
    if (counter) n = Number(counter[1]) + 1;
    const asset = line.match(/\{assets\/([\w-]+)\.pdf\}$/);
    if (asset && examples[asset[1]+'.svg']) {
      example = examples[asset[1]+'.svg'];
      n = null;
      return '\\phantomsection\\label{' + example.id + '}\n' + line;
    }
    if (n === null && line.startsWith('\\caption{'))
      return line.replace('\\caption{', '\\caption*{\\textbf{\\textcolor{sea}{' + example.caption + '.}} ');
    if (line === '\\end{figure}') {
      if (n === undefined)
        throw new Error('Unmapped figure next to ' + lines.slice(Math.max(0,i-7),i).join('\n').slice(-800));
      const label = n === null ? '' : '\\label{tilefig:' + n + '}\n';
      n = undefined;
      return label + line;
    }
    const h = line.match(/^\\((?:sub)*section)\*?\{(.+)\}\\label\{[^}]+\}$/);
    if (h) {
      const num = h[2].match(/^(?:Appendix )?([1-7A-F](?:\.[0-9]+)*)\.\s/)?.[1];
      const mark = h[1] === 'section' ? '\\paperheading{' + h[2] + '}\n' : '';
      const anchor = num ? '\\label{tilesec:' + num + '}' : '';
      // Reserve enough body text before hyperref inserts the destination.
      // Otherwise TeX can break between a bookmark and its visible heading.
      const star = line.includes('section*{') ? '\\phantomsection\n' : '';
      // Balance long two-part titles without inserting breaks into bookmarks.
      const parts = h[2].split(' and ');
      if (mark && !star && h[2].length >= 49 && parts.length === 2) {
        const join = parts[0].length < parts[1].length ? ' and\\\\' : '\\\\and ';
        line = line.replace('\\section{' + h[2] + '}', '\\section[' + h[2] + ']{' + parts.join(join) + '}');
      }
      return '\\Needspace{7\\baselineskip}\n' + mark + star + line + anchor;
    }
    if (/^\\addcontentsline\{toc\}\{subsection\}\{Abstract\}/.test(line)) return '';
    const proof = line.match(/^\\textbf\{(?:Lemma|Proposition|Corollary|Theorem) (4\.\d+)\b/);
    if (proof) return '\\Needspace{5\\baselineskip}\n\\phantomsection\\label{tileres:' + proof[1] + '}\n' + line;
    const table = line.match(/^\\emph\{Table ([6D]\.\d+)\. (.*)\}$/);
    if (table) return '\\nopagebreak\\phantomsection\\label{tiletab:' + table[1] + '}\n' +
      '{\\small\\textcolor{sea}{\\textbf{Table ' + table[1] + '.}} ' + table[2] + '\\par}';
    if (/\\tag\{4\.\d+\}/.test(line)) return line.replace(/\\tag\{(4\.\d+)\}/g, '$&\\label{tileeq:$1}');
    if (/^[A-Z]/.test(line) && line.length < 100 && lines[i+1] === '' && lines[i+2]?.startsWith('\\['))
      return '\\Needspace{6\\baselineskip}\n' + line;
    line = line.replace(/\bdriver\/CUDA\b/g, 'driver/\\allowbreak{}CUDA');
    return full ? references(line) : line;
  }).join('\n');
}
function toTex(name, input) {
  const full = name === 'paper';
  const style = 'generated/' + name + '-style.tex';
  write(style, preamble + (full ? navigation : '') +
    (draft ? draftMark : '') + '\n');
  const flags = ['--from=markdown+tex_math_dollars+footnotes', '--to=latex', '--standalone',
    '--wrap=none', '--variable=fontsize:11pt','--variable=papersize:a4','--variable=geometry:margin=23mm',
    '--variable=colorlinks:true','--variable=linkcolor:ink','--variable=urlcolor:reference',
    '--include-in-header=' + style];
  if (full || name === 'front') flags.push('--metadata=title:' + title, '--metadata=author:' + author, '--metadata=date:' + date);
  const p = run('pandoc',[input, ...flags]);
  need(!p.stderr.trim(), p.stderr);
  const instructions = '% !TeX program = xelatex\n' +
    '% Keep the assets directory beside this file.\n' +
    '% TZ=UTC SOURCE_DATE_EPOCH=' + epoch + ' tectonic --untrusted paper.tex\n';
  const output = (full ? instructions : '') + layout(p.stdout, full);
  need(!output.includes(process.cwd()) && !output.includes('../figures/'), 'Nonportable TeX path.');
  write(full ? 'paper.tex' : 'generated/' + name + '.tex', output);
}
function build(name) {
  const full = name === 'paper';
  const folder = full ? '.' : 'generated';
  const tex = folder + '/' + name + '.tex';
  const flags = ['--keep-logs','--keep-intermediates','--untrusted'];
  if (args.includes('--offline')) flags.push('--only-cached');
  const built = run('tectonic',[...flags,'--outdir=' + folder,tex]);
  const trace = built.stdout + built.stderr;
  write('generated/' + name + '-build.log', trace);
  const pdf = name + '.pdf';
  if (!full) fs.copyFileSync(folder + '/' + pdf, pdf);
  run('pdftotext',['-layout',pdf,'generated/'+name+'.txt']);
  const info = run('pdfinfo',[pdf]).stdout;
  const pages = Number(info.match(/^Pages:\s+(\d+)/m)?.[1]);
  const extracted = read('generated/'+name+'.txt').split('\f').filter(p => p.trim());
  need(pages && extracted.length === pages, 'Text extraction failed: ' + name);
  const errors = extracted.flatMap((page,i) => page.trimEnd().split('\n').at(-1).trim().replace(/^Draft\s+/, '') === String(i+1) ? [] : [i+1]);
  need(!errors.length, 'Missing or out-of-sequence page numbers in ' + name + ' on ' + errors.join(', '));
  const warnings = read(folder+'/'+name+'.log').split('\n')
    .filter(l => /(?:LaTeX|Package \S+|Class \S+) Warning:|[Oo]verfull|[Uu]nderfull|Missing character:/.test(l));
  warnings.push(...trace.split('\n').filter(l => /^warning: /i.test(l) && !/warnings were issued by|:\d+: (?:Over|Under)full/.test(l)));
  console.log(pdf + ' · ' + pages + (pages===1 ? ' page' : ' pages') + ' · ' +
    warnings.length + (warnings.length===1 ? ' warning' : ' warnings'));
  for (const w of warnings.slice(0,10)) console.log('  '+w);
  return {name,pages,warnings,sha256:hash(pdf)};
}
function sourceZip() {
  const archive = 'paper-source.zip';
  const entries = ['paper.tex', ...figures.map(f => f.asset).sort()];
  const pending = 'generated/' + archive;
  fs.rmSync(pending,{force:true});
  for (const f of entries) fs.utimesSync(f, epoch, epoch);
  run('zip',['-X','-q',pending,...entries]);
  run('unzip',['-tq',pending]);
  need(run('unzip',['-Z1',pending]).stdout.trim().split('\n').join() === entries.join(),
    'Unexpected archive contents.');
  fs.renameSync(pending,archive);
  console.log(archive + ' · ' + entries.length + ' files · SHA-256 ' + hash(archive));
}
const results = [];
if (only || args.includes('--modules')) {
  // Tectonic confines an untrusted input to its own source directory.
  fs.mkdirSync('generated/assets',{recursive:true});
  for (const {asset} of figures) fs.copyFileSync(asset, 'generated/' + asset);
  for (const {name,body} of sources) {
    const input = 'generated/' + name + '.md';
    write(input, (name === 'front' ? body.replace(/^# /m, '\\clearpage\n\n# ') : body) + '\n');
    toTex(name,input);
    if (!prepare) results.push(build(name));
  }
}
if (!only) {
  write('paper.md',assemble());
  toTex('paper','paper.md');
  const artifacts = {'paper.md':hash('paper.md'),'paper.tex':hash('paper.tex')};
  if (!prepare) {
    results.push(build('paper'));
    write('build-results.json',json(results));
    for (const name of ['paper.toc','paper.aux','paper.log','build-results.json']) artifacts[name] = hash(name);
  }
  write('reference-map.json', json({title,author,date,draft,inputs,artifacts,figures,headings,footnotes}));
}
for (const [file,old] of Object.entries(inputs)) need(hash(file) === old, 'Source changed mid-build: '+file);
if (!only && !prepare) {
  const check = run(process.execPath,['check-assembly.mjs']);
  console.log(check.stdout.trim());
  if (pack) sourceZip();
}
