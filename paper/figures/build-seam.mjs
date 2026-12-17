import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const read=name=>readFileSync(new URL('../evidence/seam/'+name,import.meta.url),'utf8');
const {handoff,resume,plate}=Function(read('model.js')+read('drawing.js')+
  ';return {handoff,resume,plate}')();
assert.deepEqual(handoff,{kept:[1401,1502,1504,1308],marked:[1308],classes:[1401,1401,1401,1308]});
assert.deepEqual(resume(372,'full').route,[]);
assert.deepEqual(resume(373,'full').route,[1308,1409,1609,1708,1807,1805,1605,1504,1502,1601]);
writeFileSync(new URL('seam.svg',import.meta.url),plate()+'\n');
