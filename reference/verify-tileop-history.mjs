// Check the projected event record against GitHub, then hash the actual bytes.
// No access token, git checkout or write permission is needed.
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

const data = JSON.parse(readFileSync(new URL('tileop-activity.json',import.meta.url)));
const repository = 'buildoak/gaussian-moat-cuda';
assert.equal(repository,data.repository);
const opts = process.argv.slice(2);
assert(opts.every(x => ['--online','--contents-only'].includes(x)));
const network = opts.includes('--online');
const checkEvents = network && !opts.includes('--contents-only');
const feeds = new Map();
const seen = new Set();
const misses = [];
let n = 0;
let previous = '';
async function get(url) {
  const res = await fetch(url, {headers:{'User-Agent':'tileop-history-check'},
    signal:AbortSignal.timeout(30000)});
  if (!res.ok) throw Error(url + ' returned HTTP ' + res.status);
  return res;
}
for (const row of data.events) {
  const {id, timestamp, ref, after, files} = row;
  assert(!seen.has(id) && Number.isSafeInteger(id));
  seen.add(id);
  assert(previous < timestamp && Date.parse(timestamp) > 0);
  previous = timestamp;
  assert.match(after,/^[0-9a-f]{40}$/);
  assert(ref.startsWith('refs/heads/'));
  if (checkEvents) {
    if (!feeds.has(ref)) {
      const url = new URL('https://api.github.com/repos/'+repository+'/activity');
      url.search = new URLSearchParams({ref,per_page:'100',direction:'asc'}).toString();
      feeds.set(ref,await (await get(url)).json());
    }
    const live = feeds.get(ref).find(x => x.id === id);
    if (!live) misses.push(id);
    else for (const k of ['id','timestamp','ref','before','after','activity_type'])
      assert.equal(live[k],row[k],String(id)+' '+k);
  }
  for (const [name,digest] of Object.entries(files)) {
    assert.match(name,/^[a-zA-Z0-9][a-zA-Z0-9_./-]+$/);
    assert(!name.includes('..'));
    assert.match(digest,/^[a-f0-9]{64}$/);
    if (network) {
      const raw = await get('https://raw.githubusercontent.com/'+repository+'/'+after+'/'+name);
      const got = createHash('sha256').update(Buffer.from(await raw.arrayBuffer())).digest('hex');
      assert.equal(got,digest,after+' '+name);
    }
    ++n;
  }
}
assert.equal(seen.size,14);
assert.equal(n,25);
console.log(network ? 'Verified '+n+' pinned files.' : 'Structure only. Use --online to check GitHub.');
if (checkEvents) {
  console.log((seen.size-misses.length)+' of '+seen.size+' events visible and matching in the first 100 events per branch.');
  if (misses.length) {
    console.error('Missing event IDs. Check feed retention and pagination.', misses);
    process.exitCode = 2;
  }
}
