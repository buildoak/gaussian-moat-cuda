// Run from a full checkout. The interactive view uses these very same routines.
import {readFileSync, writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const read = name => readFileSync(new URL('../evidence/letters/'+name,import.meta.url),'utf8');
const {farms,selectedPair,decode,plate,sweep,mail} =
  Function(read('model.js')+read('art.js')+
    ';return {farms,selectedPair,decode,plate,sweep,mail}')();
const a=farms(35,47), b=farms(35,48);
const left=selectedPair(a), right=selectedPair(b);
for (let i=0;i<2;i++) {
  const tile=left[i], moved=right[i];
  assert.deepEqual(tilesites(tile),tilesites(moved));
  assert.deepEqual(decode(tile.letter).lists[3-i],i?[2,2,3]:[2,3,5]);
  assert.deepEqual(Array.from(tile.letter).flatMap((v,k)=>v===moved.letter[k]?[]:[k]),[212]);
  assert.equal(tile.letter[212],i?10:4);
  assert.equal(moved.letter[212],0);
}
function tilesites(tile) {return tile.points.map(({x,y})=>[x,y]);}
assert.deepEqual([a,b].map(x=>sweep(mail(x)).at(-1).yes),[true,false]);
writeFileSync(new URL('letters.svg',import.meta.url),plate(a)+'\n');
