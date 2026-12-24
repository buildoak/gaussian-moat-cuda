// The Markdown is the sole text source. IDs belong to the drawings and to
// the lettered sections. Only a drawing's printed number depends on order.
import fs from 'node:fs';
import {createHash} from 'node:crypto';

export const title = 'Global Connectivity in Implicit Graphs via Independent Local Computations';
export const subtitle = 'The Gaussian Moat Problem at Trillion-Prime Scale';
export const author = 'Nick Oak';
export const date = '23 December 2026';
export const editions = ['manuscript'];
const core = ['01-problem', '02-related-work', '03-algorithm', '04-correctness',
  '05-campaign-methodology', '06-results-performance', '07-further-work'];
const supplements = ['appendix-a-cuda', 'appendix-b-composition-execution',
  'appendix-c-verification', 'appendix-d-additional-results', 'appendix-e-proof-details', 'appendix-f-lean'];
// Use the same short titles at the point of use and in the reading guide.
const guide = {
  A:['CUDA','Sieving and testing in parallel','Concurrent unions in the halo','Ordering ports on the GPU','Collar tests and packing','A full-size tile and its report'],
  B:['Host','Updating the frontier on the CPU','Scheduling and tracing a walk'],
  C:['Verification','Varying the radii','Arithmetic and storage checks','Two complete path certificates','What the independent checks cover','Counts and timing intervals'],
  D:['Measurements','Time and memory in a full scan','Early exit and complete scans','The CUDA corrections','Independent CPU scans','The K26 and K32 censuses','Pairs of timed runs','The K34 join and detour','Counting crossings at each width','Certifying compulsory jumps','Measuring the island'],
  E:['Proofs','Coverage and radial tests','Collars and witnesses','Attaining the height bound','Counting live classes','The minimum message'],
  F:['Lean','From the lattice to the frontier','Two complete calculations','Counting each reachable prime once','A detour via a representative']
};
const modules = ['front', ...core, ...supplements, 'back'];
export const read = file => fs.readFileSync(file, 'utf8');
export const hash = file => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
export const json = value => JSON.stringify(value, null, 2) + '\n';
export function need(condition, message) { if (!condition) throw new Error(message); }
const ids = JSON.parse(read('figure-ids.json'));
const examples = JSON.parse(read('examples.json'));
const drawings = [...Object.keys(ids), ...Object.keys(examples)];
need(new Set(Object.values(ids)).size === Object.keys(ids).length &&
  Object.values(ids).every(n => Number.isInteger(n) && n > 0), 'Repeated or invalid figure ID.');
export const files = ['btw-research.svg','references.bib','README.md','assembly.mjs', 'build.mjs', 'build.sh', 'layout.mjs', 'check-assembly.mjs',
  'figure-ids.json', 'examples.json', ...modules.map(n => n + '.md'), ...drawings.map(n => '../figures/' + n)];
export const checksums = names => Object.fromEntries(names.map(f => [f, hash(f)]));

export function checkPublic(text, source) {
  const problem = text.match(/(?:\/(?:Users|home|private|tmp)\/|file:\/\/|\.\.\/|\b(?:localhost|_workbench|pratchett-os|TODO|FIXME|TBD|DRAFT|REVIEW-RADIUS)\b|Draft (?:note|follow-up)|awaiting (?:author )?review|editorial note|author.review draft)/);
  need(!problem, source + ' has a local path or editorial marker: ' + problem?.[0]);
}

// Each marked block is a set of whole paragraphs. Reject malformed pairs
// rather than silently dropping text or accidentally publishing a comment.
function moduleSource(name, edition) {
  const raw = read(name + '.md').replace(/\r\n/g, '\n').replace(/^---\n[\s\S]*?\n---\n/, '').trim();
  const text = raw;
  for (const marker of text.matchAll(/<!--.*?-->/gs)) {
    need(core.includes(name) && /^<!-- insert [A-F]\.\d+ -->$/.test(marker[0]), 'Unknown marker in ' + name);
  }
  return text.replace(/\[\^([\w-]+)\]/g, '[^' + name.replace(/^appendix-/, '') + '-$1]');
}

function footnotes(text, notes) {
  const definitions = [...text.matchAll(/^\[\^([\w-]+)\]:/gm)].map(m => m[1]);
  const used = new Map();
  const result = text.replace(/\[\^([\w-]+)\](:?)/g, (marker,key,colon) => {
    const label = 'tilefn:' + key;
    if (colon) return marker + ' \\label{' + label + '}';
    need(definitions.includes(key), 'Undefined footnote ' + key);
    const calls = (used.get(key) || 0) + 1;
    used.set(key, calls);
    return calls === 1 ? marker : '\\textsuperscript{\\ref{' + label + '}}';
  });
  need(definitions.length === used.size, 'Repeated or unused footnotes: ' +
    definitions.filter((k,i) => !used.has(k) || definitions.indexOf(k)!==i).join(', '));
  for (const [key,calls] of used) notes.push({key,calls});
  return result;
}

function drawing(line, figures, owner) {
  const match = line.match(/\]\(\.\.\/figures\/([\w-]+\.svg)\)\{width=([0-9.]+)%\}\s*$/);
  need(match, 'Expected ../figures/name.svg and a percent width: ' + line.slice(-100));
  const [,file,percent] = match;
  need(drawings.includes(file) && !figures.some(f => f.file === file), 'Unknown or repeated drawing ' + file);
  const master = '../figures/' + file, svg = read(master);
  const label = svg.match(/<title\b[^>]*>([^<]+)<\/title>/)?.[1];
  const width = Number(svg.match(/viewBox="0 0 ([0-9.]+) /)?.[1]);
  const labels = [...svg.matchAll(/font-size="([0-9.]+)"/g)].map(m => +m[1]);
  const points = Math.min(...labels) * 164 * Number(percent) * 72 / (100 * width * 25.4);
  need(label && /^[\w,. \u2013?-]+$/.test(label), 'Check SVG title of ' + file);
  need(labels.length && points >= 8 && +percent <= 100, 'Check label size in ' + file);
  const asset = 'assets/' + file.replace(/\.svg$/, '.pdf');
  const number = ids[file] ? 1 + figures.filter(f => f.number).length : null;
  const key = number ? 'tilefig:' + ids[file] : examples[file].id;
  const caption = number ? 'Figure ' + number : examples[file].caption;
  figures.push({key,file,asset,owner,label,caption,number,sourceId:ids[file] ?? null,minLabelPt:+points.toFixed(2)});
  return line.replace(master, asset);
}

export function assemble(edition) {
  need(editions.includes(edition), 'Unknown edition ' + edition);
  const modulesByName = new Map(modules.map(name => [name, moduleSource(name, edition)]));
  const groups = [], details = new Map(), placements = [];
  for (const name of supplements) {
    const [header,...units] = modulesByName.get(name).split(/(?=^## )/m);
    const letter = name[9].toUpperCase();
    need(new RegExp('^# Appendix ' + letter + '\\. [^\\n]+$').test(header.trim()) && units.length,
      'Expected one heading immediately before ' + letter + '.1 in ' + name);
    const [nameOnMap,...topics] = guide[letter];
    need(topics.length === units.length, 'Check detail map ' + letter);
    const group = {letter, title:header.trim().slice(14), nameOnMap, topics, units:[]};
    groups.push(group);
    for (const [i,unit] of units.entries()) {
      const id = letter + '.' + (i+1);
      need(unit.startsWith('## ' + id + '. '), 'Missing or out of order ' + id);
      group.units.push(id);
      details.set(id,{body:unit.trim(),topic:topics[i]});
    }
  }
  const abstract = modulesByName.get('front');
  need(abstract.startsWith('## Abstract {-}\n') && !/\n#+ /.test(abstract),
    'Expected only the abstract in front.md.');
  const pieces = [abstract, '\\clearpage', '\\contentsmap'];
  for (const name of core) {
    const body = modulesByName.get(name);
    const chapter = Number(name.slice(0,2));
    need(body.startsWith('# ' + chapter + '. '), 'Missing chapter heading in ' + name);
    // Every call points to one appendix subsection. Each has its own return address.
    const markers = /^<!-- insert [A-F]\.\d+ -->(?:\s*<!-- insert [A-F]\.\d+ -->)*$/gm;
    const numbered = body.replace(markers, (block,at) => {
      const ids = [...block.matchAll(/insert ([A-F]\.\d+)/g)].map(m => m[1]);
      const origin = [...body.slice(0,at).matchAll(/^#+ (\d+(?:\.\d+)*)\. /gm)].at(-1)?.[1];
      need(origin, 'No parent section for ' + ids.join());
      for (const id of ids) {
        need(details.has(id) && !placements.some(p => p.id === id), 'Unknown or repeated insertion ' + id);
        placements.push({id,topic:details.get(id).topic,origin,returnTarget:'tilecall:' + id});
      }
      return ids.map(id => '\\noteline{' + id + '}').join('\n\n');
    });
    pieces.push(numbered);
  }
  const back = modulesByName.get('back');
  const refs = back.indexOf('# References {-}');
  need(refs > 0, 'Missing references.');
  pieces.push(back.slice(0,refs).trim(), back.slice(refs).trim());
  for (const [j,name] of supplements.entries()) {
    pieces.push(modulesByName.get(name).split(/(?=^## )/m)[0].trim());
    for(const id of groups[j].units) {
      pieces.push(details.get(id).body,'\\backline{' + id + '}');
    }
  }
  const missing = [...details.keys()].filter(id => !placements.some(p => p.id === id));
  need(!missing.length, 'Missing insertions: ' + missing.join(', '));
  pieces.push('\\clearpage', '\\figuremap');
  const headings = [], figures = [], notes = [];
  let owner;
  const body = pieces.join('\n\n').split('\n').map(line => {
    const heading = line.match(/^(#{1,3}) (.+)$/);
    if (heading) {
      const title = heading[2].replace(/\s+\{[^}]*\}$/, '');
      const id = title.match(/^(?:Appendix )?([1-7A-F](?:\.\d+)*)\. /)?.[1];
      const key = 'tilesec:' + (id || 'intro-' + headings.length);
      need(!headings.some(h => h.key === key), 'Repeated heading ' + title);
      headings.push({title,id,key,depth:heading[1].length});
      owner = id || title;
    }
    return line.startsWith('![') ? drawing(line,figures,owner) : line;
  }).join('\n');
  const absent = drawings.filter(file => !figures.some(f => f.file === file));
  need(!absent.length,'Missing drawings: ' + absent.join(', '));
  const text = footnotes(body,notes).replace(/^(\\renewcommand\{\\arraystretch\})\{1\.18\}/gm,'$1{1.08}') + '\n';
  checkPublic(text,edition);
  need(!/<!--|-->|\\setcounter\{figure\}/.test(text), 'Stray markup in ' + edition);
  need(headings.filter(h => h.depth === 1 && h.id).map(h => h.id).join() === '1,2,3,4,5,6,7,A,B,C,D,E,F',
    'Keep the seven numbered chapters together, followed by the appendices.');
  return {edition,text,groups,placements,headings,figures,notes};
}
