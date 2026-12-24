// Run the farmers in other threads. Send their letters back in batches of one column.
// From the repo root, try: node paper/evidence/letters/order.mjs --trace
import {Worker, isMainThread, parentPort} from 'node:worker_threads';
import {once} from 'node:events';
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

// Use exactly the local model in the offline experiment. No dependencies.
const code = readFileSync(new URL('model.js', import.meta.url), 'utf8');
const {side, active, survey, openColumn, farms, mail, sweep} =
  Function(code + '\nreturn {side, active, survey, openColumn, farms, mail, sweep}')();

if (!isMainThread) {
  parentPort.on('message', ([i, j, R]) => {
    const {letter} = survey(i, j, 35, R);
    // Transfer the 256 bytes. The caller already knows whose letter this is.
    parentPort.postMessage(letter, [letter.buffer]);
  });
}

// Determine the required addresses before asking any farmer to look for primes.
function plan(R) {
  const columns = [];
  for (let i = 0; i * side <= R; ++i) {
    const rows = [];
    for (let j = 0; j * side <= R; ++j) if (active(i, j, 35, R)) rows.push(j);
    if (rows.length) columns.push(rows);
  }
  return columns;
}

// Reverse the order inside each window. With width one the result is 0,1,2,...
function order(n, width) {
  const seq = [];
  for (let i = 0; i < n; i += width)
    for (let k = Math.min(i + width, n) - 1; k >= i; --k) seq.push(k);
  return seq;
}

// This half needs the plan and the letters. It has no use for a prime.
function collector(columns, checkColumn = () => {}) {
  const inbox = new Map();
  const hash = createHash('sha256');
  let f = {i: -1, right: new Map(), marks: [], yes: false};
  let delivered = 0, waiting = 0, peak = 0, classes = 0, decision = null;
  function receive(i, batch) {
    if (!Number.isInteger(i) || i <= f.i || !columns[i] || inbox.has(i))
      throw Error('unexpected or duplicate column');
    if (batch.length !== columns[i].length || batch.some((job,k) =>
        job.i !== i || job.j !== columns[i][k])) throw Error('wrong address or incomplete batch');
    inbox.set(i, batch);
    delivered += batch.length;
    waiting += batch.length;
    const unread = waiting;
    peak = Math.max(peak, unread);
    while (inbox.has(f.i + 1)) {
      const ready = inbox.get(f.i + 1);
      inbox.delete(f.i + 1);
      f = openColumn(f, ready);
      for (const {letter} of ready) hash.update(letter);
      waiting -= ready.length;
      classes = Math.max(classes, f.marks.length);
      checkColumn(f);
      // Continue to the end so we can compare exactly the same workload.
      if (f.yes && !decision) decision = {column: f.i, delivered};
    }
    return {i, unread, readThrough: f.i, waiting, delivered};
  }
  function finish() {
    if (inbox.size || f.i + 1 !== columns.length) throw Error('missing column');
    return {yes: f.yes, delivered, peak, classes, decision, sha256: hash.digest('hex')};
  }
  return {receive, finish};
}

async function run(workers, R, sequence, checkColumn, trace) {
  const columns = plan(R);
  const post = collector(columns, checkColumn);
  const arrivals = [];
  for (const i of sequence) {
    const batch = [];
    // A worker has at most one outstanding address. Its response is the letter alone.
    await Promise.all(workers.map(async (worker, k) => {
      for (let t = k; t < columns[i].length; t += workers.length) {
        const j = columns[i][t];
        const reply = once(worker, 'message');
        worker.postMessage([i, j, R]);
        const [letter] = await reply;
        batch[t] = {i, j, letter};
      }
    }));
    const s = post.receive(i, batch);
    arrivals.push(s);
    if (trace) console.log('  Received column', i, '| read through', s.readThrough,
                          '| waiting', s.waiting, '| delivered', s.delivered);
  }
  return {...post.finish(), arrivals};
}

function rejectBadMail() {
  const columns = plan(47);
  const first = mail(farms(35, 47)).filter(x => !x.i);
  const post = collector(columns);
  assert.throws(() => post.finish(), /missing/);
  assert.throws(() => post.receive(0, first.slice(1)), /incomplete/);
  assert.throws(() => post.receive(0, first.slice().reverse()), /address/);
  const damaged = structuredClone(first);
  damaged[0].letter[228] = 1;
  assert.throws(() => collector(columns).receive(0, damaged), /invalid/);
  post.receive(0, first);
  assert.throws(() => post.receive(0, first), /duplicate/);
  const delayed = collector(columns);
  const second = mail(farms(35, 47)).filter(x => x.i === 1);
  delayed.receive(1, second);
  assert.throws(() => delayed.receive(1, second), /duplicate/);
  assert.throws(() => delayed.finish(), /missing/);
}

async function demonstrate(n, check, trace, json = false) {
  const workers = [], runs = [];
  try {
    for (let i = 0; i < n; ++i) workers.push(new Worker(new URL(import.meta.url)));
    for (const R of [47, 48]) {
      const columns = plan(R);
      const total = columns.flat().length;
      const baseline = check ? mail(farms(35, R)) : null;
      const reference = check ? sweep(baseline) : null;
      const verify = check ? state => assert.deepEqual(state, reference[state.i+1]) : undefined;
      let digest;
      if (!json) console.log('\nOuter radius', R, '|', n, 'workers | letters by column', columns.map(x => x.length).join(' '));
      for (const width of [1, 2, columns.length]) {
        const seq = order(columns.length, width);
        const result = await run(workers, R, seq, verify, trace);
        digest ??= result.sha256;
        assert.equal(result.sha256, digest);
        assert.equal(result.delivered, total);
        assert.equal(result.yes, R === 47);
        assert.equal(result.classes, 5);
        assert.equal(result.peak, {47:{1:5,2:9,7:28},48:{1:5,2:10,7:30}}[R][width]);
        assert.deepEqual(result.decision, R === 47 ? {column:3, delivered:width === 7 ? 28 : 16} : null);
        runs.push({R, workers: n, ...result});
        if (!json) console.log('Order',seq.join(' '),' | peak letters',result.peak,' | peak classes',result.classes,
                    '|',result.yes ? 'yes' : 'no','after',result.decision?.delivered ?? total,'deliveries');
      }
      if (check) {
        const h = createHash('sha256');
        for (const {letter} of baseline) h.update(letter);
        assert.equal(h.digest('hex'), digest);
        // Put the even columns before the odd ones. No window assumption in the reader.
        const mixed = await run(workers, R, [0,2,4,6,1,3,5], verify, false);
        assert.equal(mixed.sha256, digest);
        assert.equal(mixed.yes, R === 47);
      }
      if (!json) console.log('SHA-256 of the same letters in reading order', digest);
    }
  } finally {
    await Promise.all(workers.map(w => w.terminate()));
  }
  return runs;
}

if (isMainThread) {
  const args = process.argv.slice(2);
  const json = args.includes('--json');
  if ((json && args.length !== 1) || args.some(a => !['--trace','--check','--json'].includes(a)))
    throw Error('Use node order.mjs [--trace] [--check] or node order.mjs --json');
  const check = args.includes('--check');
  if (check) {
    rejectBadMail();
    await demonstrate(1, true, false);
  }
  const runs = await demonstrate(4, check, args.includes('--trace'), json);
  if (json) console.log(JSON.stringify(runs));
  else console.log('\nCount unread letters just before processing each batch. Count frontier classes just after each column.');
}
