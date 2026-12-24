// Inspect the PDF destinations and printed captions. Checking the TeX
// source alone cannot detect a target stranded on the preceding sheet.
import {title,subtitle,author,date,need,checkPublic} from './assembly.mjs';

function groups(line) {
  const fields = [];
  let depth = 0, start;
  for (let i=0; i<line.length; i++) {
    if (line[i] === '\\' && /[{}\\]/.test(line[i+1])) { ++i; continue; }
    if (line[i] === '{' && depth++ === 0) start = i+1;
    if (line[i] === '}' && --depth === 0) fields.push(line.slice(start,i));
  }
  return fields;
}
export function audit(paper,inspect,read) {
  const errors = [];
  const check = (ok,msg) => { if (!ok) errors.push(msg); };
  const pdf = 'paper.pdf', tex = read('paper.tex');
  const manuscript = paper.text;
  const impala = 'An impala rather than a frog: a better long jumper, with adults capable of leaps up to 10 metres ([Zoo de La Palmyre](https://www.zoo-palmyre.fr/en/impala)). I have always wanted to tame an impala; teaching it to cross stepping stones seemed a good start.';
  check(manuscript.includes('\\label{tilefn:01-problem-impala} ' + impala + '\n'), 'Check the impala footnote.');
  check(manuscript.includes('Inter-plot Reachability Service (IRS)') &&
    manuscript.includes('\\label{tilefn:03-algorithm-irs} Also known as Impala Reporting Service.\n'),
    'Check the IRS name and footnote.');
  const prose = manuscript.replace(/https?:\/\/[^\s)]+/g,'');
  check(!/\b(?:blue|grey|gray|orange|red|green|teal|magenta|purple|violet|amber|gold|yellow|navy|ochre|colou?red|colou?rs?)\b/i.test(prose),
    'Use position, shape or meaning to identify drawings.');
  check(!/^#+ Introduction\b/im.test(prose) &&
    paper.headings.filter(h => h.depth === 1 && h.id).map(h => h.id).join() === '1,2,3,4,5,6,7,A,B,C,D,E,F',
    'Check the seven numbered sections.');
  // These six displays are raw TeX in the Markdown. Every step must reach
  // the typesetter in the same order, including its indentation and math.
  const steps = body => [...body.matchAll(/^1 & [\s\S]*?(?=\n\\end\{tabular\})/gm)].map(m => m[0].split('\n'));
  const procedures = steps(manuscript);
  check(procedures.map(rows => rows.length).join() === '18,18,17,18,21,25' &&
    procedures.every(rows => rows.every((line,i) => line.startsWith((i+1) + ' & '))) &&
    JSON.stringify(steps(tex)) === JSON.stringify(procedures), 'Missing or altered pseudocode.');
  const warnings = read('paper.log').split('\n').filter(l =>
    /(?:LaTeX|Package \S+|Class \S+) Warning:|[Oo]verfull|[Uu]nderfull|Missing character:/.test(l));
  warnings.push(...read('build.log').split('\n').filter(l =>
    /^warning: /i.test(l) && !/warnings were issued by|:\d+: (?:Over|Under)full/.test(l)));
  errors.push(...warnings);
  const info = inspect('pdfinfo',pdf);
  const pages = inspect('pdftotext','-layout',pdf,'-').trimEnd().split('\f');
  const count = +info.match(/^Pages:\s+(\d+)/m)?.[1];
  const urls = [...inspect('pdfinfo','-url',pdf).matchAll(/^\s*\d+\s+\S+\s+(.+)$/gm)].map(m => m[1].trim());
  const dest = new Map([...inspect('pdfinfo','-dests',pdf).matchAll(/^\s*(\d+)\s+\[.*?\]\s+"(.+)"$/gm)]
    .map(m => [m[2],+m[1]]));
  check(pages.length === count && count > 0, 'Page count mismatch.');
  check(info.match(/^Title:\s+(.+)$/m)?.[1] === title && info.match(/^Author:\s+(.+)$/m)?.[1] === author,
    'Wrong title or author in PDF metadata.');
  check(pages[0].replace(/\s+/g,' ').includes(title) && pages[0].replace(/\s+/g,' ').includes(subtitle) && pages[0].includes(author) && pages[0].includes(date),
    'Title page mismatch.');
  check(/^Page size:.*\(A4\)/m.test(info), 'Expected A4.');
  check(/^JavaScript:\s+no$/m.test(info) && /^Encrypted:\s+no$/m.test(info), 'Unexpected PDF features.');
  check(inspect('pdfimages','-list',pdf).trim().split('\n').length === 2, 'Found a raster image.');
  check(!/\sno\s+(?:yes|no)\s+(?:yes|no)\s+\d+\s+\d+\s*$/m.test(inspect('pdffonts',pdf)), 'Unembedded font.');
  const text = pages.join('\n');
  check(!/\[\^[^\]\n]+\]|\?\?|�/.test(text),'Unresolved markers or missing glyphs in PDF.');
  checkPublic([tex,text,...urls].join('\n'),pdf);
  check((text.match(/^Appendix [A-F]\./gm) || []).length >= 6, 'Missing appendix title.');
  for (const url of urls) check(/^(https?:\/\/|mailto:)/.test(url),'Nonportable PDF link ' + url);
  // Detect dropped hyperlinks even when the visible words and the TeX are intact.
  // A link crossing a printed line may yield more than one PDF annotation.
  const external = new Set(urls);
  const planned = new Set([...tex.matchAll(/\\(?:href|url)\{(https?:\/\/[^{}]+)\}/g)]
    .map(match => match[1].replace(/\\([#%_&])/g,'$1')));
  for (const url of planned) check(external.has(url),'Source link missing from PDF ' + url);
  for (const url of external) if (/^https?:/.test(url))
    check(planned.has(url),'PDF link missing from source ' + url);
  for (const [,image] of tex.matchAll(/^\\includegraphics.*\{([^}]+)\}$/gm))
    check(paper.figures.some(f => f.asset === image), 'Unpacked figure ' + image);
  const boxes = inspect('pdftotext','-bbox',pdf,'-').split('<page ').slice(1);
  check(boxes.length === count,'Could not inspect all pages.');
  for (const [i,page] of pages.entries()) {
    const n = i+1;
    check(page.trimEnd().split('\n').at(-1).trim() === String(n), 'Wrong visible folio on page ' + n);
    check(dest.get('page.' + n) === n,'Missing page destination ' + n);
    for (const [,x,y,u,v] of boxes[i].matchAll(/<word xMin="([\d.-]+)" yMin="([\d.-]+)" xMax="([\d.-]+)" yMax="([\d.-]+)">/g)) {
      // Allow five points of optical overhang outside the 23 mm margins.
      if (+x < 60 || +u > 535 || +y < 20 || +v > 823) {
        errors.push('Text outside the print area on page ' + n);
        break;
      }
    }
  }
  const labels = new Map();
  for (const line of read('paper.aux').split('\n').filter(l => l.startsWith('\\newlabel{tile'))) {
    const [key,fields] = groups(line);
    const [value,page,,anchor] = groups(fields);
    check(!labels.has(key),'Repeated label ' + key);
    check(dest.get(anchor) === +page,'Bad PDF destination for ' + key);
    labels.set(key,{page:+page,value,anchor});
  }
  const pageOf = key => {
    check(labels.has(key), 'Missing destination ' + key);
    return labels.get(key)?.page;
  };
  for (const [,key] of tex.matchAll(/\\hyperref\[(tile[\w.:_-]+)\]/g)) pageOf(key);
  for (const [,key] of tex.matchAll(/\\maprow\{(tile[\w.:_-]+)\}/g)) pageOf(key);
  check(pageOf('tilecontents') === 2 && pageOf('tileindex') === count, 'Split or missing index.');
  const headings = paper.headings.map(h => ({...h,page:pageOf(h.key)}));
  check(headings[0].title === 'Abstract' && headings[0].page === 1 &&
    headings[1].id === '1' && headings[1].page === 3, 'Expected abstract, contents, then Section 1.');
  check(pages[1].includes('How to read this paper') && pages[1].includes('Theorem 14'), 'Reading guide missing from map.');
  for(const [,id] of tex.matchAll(/\\gotoSec\{([\d.]+)\}/g)) pageOf('tilesec:' + id);
  check(tex.includes('\\hyperref[tileres:14]'), 'No direct link to the main theorem.');
  check(tex.includes('\\usepackage[unicode,hidelinks]{hyperref}'), 'Check link colour.');
  const compact = s => s.replace(/\s+/g,'');
  const printedMap = compact(pages[1]).replace(/\.{2,}/g,'');
  check(tex.includes('\\hyperref[tilecall:A.1]{end of \\S3.2.1}') &&
    tex.includes('\\hyperref[tilesec:A.1]{A.1}'), 'Missing example in the reading guide.');
  const appendixOrder = 'A.1 A.2 A.3 A.4 A.5 B.1 B.2 C.1 C.2 C.3 C.4 C.5 D.1 D.2 D.3 D.4 D.5 D.6 D.7 D.8 D.9 D.10 E.1 E.2 E.3 E.4 E.5 F.1 F.2 F.3 F.4';
  check(paper.placements.map(p => p.id).sort((a,b) => a.localeCompare(b,'en',{numeric:true})).join(' ') === appendixOrder, 'Check the 31 calls.');
  check(headings.filter(h => /^[A-F]\.\d+$/.test(h.id)).map(h => h.id).join(' ') === appendixOrder,
    'Check the order of the appendices.');
  const startAppendices = pageOf('tilesec:A');
  check(startAppendices > pageOf('tilesec:7.6'), 'Appendices must follow all of Section 7.');
  const endMatter = ['Software and computational records', 'Thanks', 'On the use of AI', 'References'].map(
    name => headings.find(h => h.title === name)?.page);
  check(endMatter.every((p,i) => p > (i ? endMatter[i-1] : pageOf('tilesec:7.6')) && p < startAppendices), 'Missing closing material before the appendices.');
  check(pageOf('tilesec:4.10') < pageOf('tilesec:5'), 'General joining argument should close Section 4.');
  const placements = paper.placements.map(p => {
    const page = pageOf('tilesec:' + p.id);
    const originPage = pageOf('tilesec:' + p.origin);
    const returnPage = pageOf(p.returnTarget);
    check(returnPage >= originPage && page >= returnPage, 'Misplaced technical detail ' + p.id);
    check(tex.includes('\\stepref{' + p.id + '}'), 'Missing map link to ' + p.id);
    check(pages[1].includes(p.id + ' ') && printedMap.includes(compact(p.id + p.topic + page)),
      'Missing or incorrect map entry for ' + p.id);
    check(tex.includes('\\hyperref[tilesec:' + p.id + ']{' + p.id + '\\enspace ' + p.topic +
      ', p.~\\pageref*{tilesec:' + p.id + '}}') &&
      compact(pages[returnPage-1] || '').includes(compact(p.id + p.topic + ',p.' + page)),
      'Missing or incorrect note reference ' + p.id);
    check(tex.includes('\\hyperref[' + p.returnTarget + ']{Back to \\S' + p.origin +
      ', p.~\\pageref*{' + p.returnTarget + '}}') &&
      compact(pages[page-1] || '').includes('Backto§' + p.origin + ',p.' + returnPage),
      'Missing or incorrect return link for ' + p.id);
    const lastPage = pageOf('tileend:' + p.id);
    const back = '\\hyperref[' + p.returnTarget + ']{Back to \\S' + p.origin +
      ', p.~\\pageref*{' + p.returnTarget + '}}';
    check(returnPage < startAppendices && page >= startAppendices && lastPage >= page &&
      tex.split(back).length === 3 &&
      compact(pages[lastPage-1] || '').includes('Backto§' + p.origin + ',p.' + returnPage),
      'Missing second return link, or wrong order at ' + p.id);
    return {...p,page,originPage,returnPage,lastPage};
  });
  check(placements.length === 31, 'Expected all 31 appendix subsections.');
  check(pageOf('tilesec:B.1') === pageOf('tilesec:B.1.1') &&
    pageOf('tilesec:B.2') === pageOf('tilesec:B.2.1'), 'Stranded host detail heading.');
  check(['1','1.4','1.5','2','3.1','3.2','3.2.5','3.3','3.4','3.5','4.1','4.2','4.9','5','6'].every(id =>
    tex.includes('\\gotoSec{' + id + '}')), 'Incomplete reading guide.');
  const formal = pages[pageOf('tilesec:4.9')-1]?.replace(/\s+/g,' ');
  check(['Evidence supplied','What follows','Valid reports for a prefix','Valid reports for every column',
    'A path of primes in the annulus'].every(s => formal?.includes(s)), 'Split or missing evidence table.');
  const figures = paper.figures.map((f,i) => {
    const page = pageOf(f.key);
    check(!f.number || +labels.get(f.key)?.value === f.number, 'Wrong printed number for ' + f.key);
    check(pages[page-1]?.split('\n').some(l => l.trim().startsWith(f.caption + '. ')),
      'Caption mismatch for ' + f.caption + ' on page ' + page);
    if (i) check(page >= pageOf(paper.figures[i-1].key), 'Out-of-order figure ' + f.file);
    return {...f,page};
  });
  // The link key is permanent. Its printed number follows the new page order.
  for (const [,key,n] of tex.matchAll(/\\hyperref\[(tilefig:\d+)\]\{(?:Figures?~)?(\d+)\}/g))
    check(+labels.get(key)?.value === +n,'Wrong figure reference for ' + key);
  check(pageOf('tilefig:11') === pageOf('tilefig:12'), 'The two overview figures must share one sheet.');
  const notes = paper.notes.map((f,i) => {
    const key = 'tilefn:' + f.key;
    const number = +labels.get(key)?.value;
    check(number === i+1 && tex.split('\\ref{' + key + '}').length === f.calls,'Footnote mismatch ' + f.key);
    return {...f,number,page:pageOf(key)};
  });
  check(notes.length === [...tex.matchAll(/\\footnote\{/g)].length,'Unexpected footnote count.');
  const tables = [...paper.text.matchAll(/^\*Table ([\dA-F]+\.\d+)\. /gm)].map(([,id]) => {
    const page = pageOf('tiletab:' + id);
    check(pages[page-1]?.includes('Table ' + id + '. '),'Table caption mismatch for ' + id);
    return {id,page};
  });
  const results = [...paper.text.matchAll(/^\*\*(Lemma|Theorem|Proposition|Corollary) (\d+)\b/gm)]
    .map(([,kind,id]) => ({kind,id,page:pageOf('tileres:' + id)}));
  const equations = [...paper.text.matchAll(/\\tag\{(4\.\d+)\}/g)]
    .map(([,id]) => ({id,page:pageOf('tileeq:' + id)}));
  const numberedFigures = figures.filter(f => f.number).length;
  check(numberedFigures === 55 && figures.length === 58, 'Expected 55 numbered figures and three examples.');
  for (const [set,n,kind] of [[results,18,'result'],[equations,11,'equation']])
    check(set.length === n && set.every((o,i) => o.id === (kind === 'result' ? '' : '4.') + (i+1)), 'Check ' + kind + ' numbering.');
  const summary = {pages:count,numberedFigures,workedExamples:figures.length-numberedFigures,
    appendixCalls:placements.length,procedures:procedures.length,pseudocodeLines:procedures.flat().length,
    minLabelPt:Math.min(...figures.map(f => f.minLabelPt)),destinations:dest.size,
    externalURLs:new Set(urls).size,headings:headings.length,tables:tables.length,
    mathematicalResults:results.length,equations:equations.length,footnotes:notes.length};
  need(!errors.length, paper.edition + ' assembly errors\n' + errors.slice(0,40).join('\n'));
  return {title,subtitle,author,date,edition:paper.edition,summary,headings,placements,figures,footnotes:notes,
    results,equations,tables,destinations:Object.fromEntries(labels),errors};
}
