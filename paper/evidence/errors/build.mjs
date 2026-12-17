import {readFileSync, writeFileSync} from 'node:fs';
import {search} from './graph.mjs';
import {closeup, svg} from './drawing.mjs';

const path = f => new URL(f, import.meta.url);
const read = f => readFileSync(path(f),'utf8');

function comparison() {
  const ink = '#152f37', grey = '#496164', rust = '#ac3718';
  const text = (x,y,s,size=18,color=ink,style='') =>
    '<text x="'+x+'" y="'+y+'" fill="'+color+'" font-size="'+size+'" '+style+'>'+s+'</text>';
  const serif = 'font-family="Georgia, Times New Roman, serif"';
  const bold = 'font-weight="bold"';
  function side(R,x) {
    const g = search(R,true), before = search(R,false);
    const pic = closeup(g,'ring'+R).replace('<svg ','<svg x="0" y="66" ');
    return '<g transform="translate('+x+' 0)">'+
      text(0,45,'35 → '+R,23,ink,bold)+
      text(110,45,R===47?'Take away one jump.':'Add one dot.',26,ink,serif)+pic+
      text(0,445,R===47?'Across → A fake moat':'A moat → A fake crossing',27,rust,serif)+
      text(0,479,before.reached.size+' → '+g.reached.size+' dots reached',19,ink,bold)+
      text(440,479,before.edges.length+' → '+g.edges.length+' jumps',19,grey,'text-anchor="end"')+
      text(0,513,R===47?'Only (17, 42) goes out of reach. It was our':'The diamond is a fake. 19² + 42² = 125 × 17.')+
      text(0,538,R===47?'only way into the blue band.':'Two more units up and we’re on a real prime.')+
      '</g>';
  }
  const body = '<rect width="940" height="610" fill="white"/>'+
    '<path d="M470 17V546M20 562H920" stroke="#c8d4d3"/>'+
    side(47,20)+side(48,480)+
    text(20,594,'9 starts each time. Jump up to 2 units.',18,grey)+
    '<circle cx="471" cy="588" r="7" fill="#006d60"/>'+text(486,594,'Reached')+
    '<circle cx="602" cy="588" r="7" fill="white" stroke="#607780" stroke-width="2"/>'+
    text(617,594,'Out of reach')+
    '<path d="M776 579l9 9-9 9-9-9Z" fill="'+rust+'"/>'+text(793,594,'Extra landing');
  return svg(940,610,'One jump. One dot.',
    'At radii 35 to 47, losing the only jump to (17, 42) leaves 33 of 34 reachable dots and hides a crossing. '+
    'At radii 35 to 48, allowing the composite (19, 42) connects (17, 42) to the prime (19, 44). '+
    'The count rises from 34 to 37, including the composite, and the real moat disappears.',body);
}

const still = comparison();
const code = ['graph.mjs','drawing.mjs'].map(f => read(f).replace(/^export /gm,'')).join('\n');
const html = read('page.in').replace('@@STILL@@',()=>still).replace('@@CODE@@',()=>code);
for (const [file,source] of [['comparison.svg',still+'\n'],['index.html',html]]) {
  if (process.argv.includes('--check')) {
    if (read(file) !== source) throw new Error(file+' is out of date. Run node build.mjs.');
  } else writeFileSync(path(file),source);
}
