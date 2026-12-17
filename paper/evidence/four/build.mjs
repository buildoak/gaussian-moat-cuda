import fs from 'node:fs';
import {fileURLToPath} from 'node:url';
process.chdir(fileURLToPath(new URL('.',import.meta.url)));
const read=f=>fs.readFileSync(f,'utf8');
const check=process.argv[2]==='--check';
if (process.argv.length!==(check?3:2)) throw Error('Use node build.mjs [--check]');
function write(name,source){
  const text=source.trimEnd()+'\n';
  if(!check) fs.writeFileSync(name,text);
  else if(read(name)!==text) throw Error('Rebuild '+name+' with node build.mjs');
}
const core=read('model.js')+read('drawing.js');
const {model,wrap,view,label,summary,ink,teal,blue,muted,rust,line}=Function(core+';return {model,wrap,view,label,summary,ink,teal,blue,muted,rust,line}')();
const images=[];
let compare='';
const title='A jump of at most two units in the Gaussian primes';
for(let i=0;i<3;i++){
  const m=model(i,false),[result,one,two]=summary(m);
  const graph=view(m,new Set(m.all),m.route,null,true);
  const count=m.inner.length+' starts · '+m.all.length+' reached · '+m.ring.length+' primes';
  const band='Inner '+m.lo+'–'+(m.lo+2)+'  ·  Outer '+(m.hi-2)+'–'+m.hi;
  const stats=label(486,61,'Radial bands',muted,19)+label(486,92,band,ink,21,'start',700)+
    label(486,130,count,teal,19)+line([486,151],[831,151],'#d2dddb')+
    label(486,203,result,ink,33,'start',700)+label(486,242,one,ink,21)+label(486,272,two,ink,21)+
    label(486,321,i===2?'Squared jump 2² + 2² = 8 > 4':'45² < 2053 < 46²',rust,20,'start',700);
  const svg=wrap(856,362,[band,count,result,one,two].join('. '),graph+stats);
  write(m.lo+'-'+m.hi+'.svg',svg);
  images.push(svg);
  compare+='<g transform="translate('+(i*460)+',0)">'+label(46,34,band,blue,24,'start',700)+
    '<g transform="translate(0,48)">'+graph+'</g>'+label(46,437,count,muted,22)+
    label(46,491,result,ink,32,'start',700)+label(46,530,one,ink,24)+label(46,563,two,ink,24)+'</g>';
}
write('comparison.svg',wrap(1380,592,title,compare));
write('index.html',read('page.html').replace('<!--PRINT-->',images.join('')).replace('/*SCRIPT*/',()=>core+read('interactive.js')));
