// Figure 21. Matching two perfectly good lists in the wrong order.
import {writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
import {slide} from '../evidence/slide/model.mjs';
import {panels} from '../evidence/slide/picture.mjs';

const scene=slide(1,0,false);
assert(!scene.all && !scene.local && scene.inferred);
assert.deepEqual(scene.pairs.map(x=>x.a.name+x.b.name),['BA','CB','DC','ED']);
writeFileSync(new URL('slide.svg',import.meta.url),panels(scene).both+'\n');
