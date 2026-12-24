// Read historical files from a local repository, with no remote access.
// node k32-summary.mjs path/to/sampled-audits > k32-coverage.json
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readdirSync, readFileSync} from 'node:fs';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';

const read = p => readFileSync(p, 'utf8');
const hash = p => createHash('sha256').update(readFileSync(p)).digest('hex');
const base =
    process.argv[2] || fileURLToPath(new URL('records', import.meta.url));
const local = name => new URL('counts/' + name, import.meta.url);
// The intervals are (lower, upper] for the inner zone and [lower, upper) for
// the outer zone. Integer square roots fix the endpoint rounding even at
// equality.
function floorRoot(n) {
  assert(n >= 0n);
  let upper = 1n;
  while (upper * upper <= n) upper *= 2n;
  let lower = 0n;
  while (upper > lower + 1n) {
    const mid = (upper + lower) / 2n;
    if (mid * mid <= n)
      lower = mid;
    else
      upper = mid;
  }
  return lower;
}
function trialPrime(n) {
  if (n < 2n || n % 2n === 0n) return n === 2n;
  for (let p = 3n; p * p <= n; p += 2n)
    if (n % p === 0n) return false;
  return true;
}
function isGaussianNorm(n) {
  if (n === 2n || (n % 4n === 1n && trialPrime(n))) return true;
  const q = floorRoot(n);
  return q * q === n && q % 4n === 3n && trialPrime(q);
}
function boundaryZones(a, b, bz) {
  const x = BigInt(a) ** 2n, y = BigInt(b) ** 2n;
  const plus = u => u + 32n + floorRoot(128n * u);
  const minus = u => u + 32n - floorRoot(128n * u);
  function check(name, first, last) {
    const candidates = [];
    for (let n = first; n <= last; n++) {
      assert(!isGaussianNorm(n));
      candidates.push(String(n));
    }
    const marker = name + ': candidate_count=' + candidates.length +
        ' candidates=[' + candidates.join(', ') + ']';
    assert(bz.includes(marker));
    return candidates;
  }
  return {
    inner: check('BZ_I', plus(x - 1n) + 1n, plus(x)),
    outer: check('BZ_O', minus(y), minus(y + 1n) - 1n)
  };
}

const computed = read(local('exact-residue-counts.tsv'));
assert.equal(computed, read(local('meissel.tsv')));
const records = computed.trim().split('\n').map(x => x.split('\t').map(Number));
assert.equal(records.length, 11);
const counts = new Map(records.map(([norm, split, inert, axis, octant]) => {
  assert.equal(split + axis + 1, octant);
  assert(norm > 0 && Number.isSafeInteger(norm) && inert > 0);
  return [norm, octant];
}));
const historicalCount = 138994584350, historicalSeconds = 80 * 3600,
      historicalRate = historicalCount / historicalSeconds;
const endpointNorm = 2106442 ** 2 + 1879505 ** 2,
      tail = Number(floorRoot(128n * BigInt(endpointNorm)));
assert(tail ** 2 <= 128 * endpointNorm && (tail + 1) ** 2 > 128 * endpointNorm);
const closure = endpointNorm + 32 + tail;
const firstPastClosure = 966419 ** 2 + 2652490 ** 2;
assert(firstPastClosure > closure);
assert(read(local('direct-boundary.txt'))
           .includes('first after ' + closure + ' is ' + firstPastClosure));
assert.equal(counts.get(closure) + 1, historicalCount);
const summary = join(base, 'summary.tsv');
const [hd, ...rs] = read(summary).trim().split(/\r?\n/).map(r => r.split('\t'));
assert.equal(rs.length, 6);
const files = readdirSync(base);
const timings = JSON.parse(read(local('timings.json')));
assert.equal(Object.keys(timings).length, 6);
const seen = new Set();
const observations = rs.map(cols => {
  const r = Object.fromEntries(hd.map((h, i) => [h, cols[i]]));
  const a = +r.r_inner, b = +r.r_outer, w = +r.width, s = +r.total_s;
  assert(
      [2823055, 2823071].includes(b) && [150000, 200000, 250000].includes(w));
  assert.equal(b - a, w);
  seen.add(a);
  const stem = 'audit-' + r.label + '-off' + r.offset + '-ri' + a + '-ro' + b;
  const path = ext => join(base, stem + '.' + ext);
  const p = timings[stem + '.profile.json'];
  assert(p && /^[0-9a-f]{64}$/.test(p.sha256));
  if (process.argv[2]) {
    assert(files.includes(stem + '.profile.json'));
    assert.equal(hash(path('profile.json')), p.sha256);
  }
  assert.deepEqual(Object.keys(p.overflow_counters).sort(), [
    'k1_cand_overflow_count', 'k4_group_overflow_count',
    'k4_prime_overflow_count', 'k5_port_overflow_count'
  ]);
  assert.equal(p.host_tileop_counters.emitted_overflow_bit_count, 0);
  assert.deepEqual(p.radii, {k_sq: 32, r_inner: a, r_outer: b, width: w});
  assert.equal(p.region, 'full-octant');
  assert(!p.early_exit_enabled && !p.early_exit_taken);
  assert.equal(p.telemetry_level, 'audit');
  assert.equal(p.device.name, 'NVIDIA GeForce RTX 4090');
  assert.equal(p.build.commit, 'fc52edce6f48');
  assert.equal(p.build.cuda_arch, 'sm_89');
  assert(
      p.command.includes('--chunk-size=200000') &&
      p.command.includes('--no-early-exit'));
  assert.equal(p.verdict, r.verdict);
  assert.equal(r.status, 'clean');
  assert.equal(p.timings_seconds.total, s);
  for (const k of ['active', 'produced', 'ingested']) {
    assert.equal(p.tiles[k], +r[k]);
    assert.equal(p.tiles[k], +r.active);
  }
  for (const k
           of ['bz_rc', 'run_rc', 'overflow_total', 'emitted_overflow',
               'sample_check_rc'])
    assert.equal(+r[k], 0);
  for (const v of Object.values(
           {...p.overflow_counters, ...p.host_tileop_counters}))
    assert.equal(v, 0);
  assert.equal(+r.sample_checked, 512);
  assert.equal(p.stats_v2.tile_samples_written, 512);
  assert(p.bz.override_used && !p.bz.checked);
  const bz = read(path('bz.log'));
  assert(bz.includes('R_inner=' + a + ' R_outer=' + b + ' K=32'));
  assert(bz.includes('PASS: no Gaussian-prime norms found in BZ_I union BZ_O'));
  const exactZoneCandidates = boundaryZones(a, b, bz);
  const sampleLog = read(path('sample-check.log'));
  assert(sampleLog.includes(
      'tile sample check PASS: checked=512 manifest=checked'));
  const samples = read(path('samples.jsonl')).trim().split(/\r?\n/);
  assert.equal(samples.length, 512);
  for (const ln of samples) {
    const z = JSON.parse(ln);
    assert(z.k_sq === 32 && z.r_inner === a && z.r_outer === b);
  }
  const count = counts.get(b * b) - counts.get(a * a - 1);
  assert(Number.isSafeInteger(count) && count > 0);
  const rate = count / s;
  const {k1_sieve: presieve, mr} = p.cuda_stage_timings_seconds;
  const digests = Object.fromEntries([
    'profile.json', 'sample-check.log', 'bz.log', 'samples.jsonl',
    'sample-manifest.json'
  ].map(ext => [ext, ext === 'profile.json' ? p.sha256 : hash(path(ext))]));
  return {
    stem,
    exactZoneCandidates,
    inner: a,
    outer: b,
    width: w,
    verdict: p.verdict,
    tiles: p.tiles.ingested,
    seconds: s,
    presieve,
    mr,
    deviceEventsOverEngine: (presieve + mr) / s,
    distinctOctantPrimes: count,
    distinctPrimesPerEngineSecond: rate,
    coverageRatio: rate / historicalRate,
    digests
  };
});
assert.equal(seen.size, 6);
const ratios = observations.map(r => r.coverageRatio);
const rates = observations.map(r => r.distinctPrimesPerEngineSecond);
console.log(JSON.stringify(
    {
      historical: {
        historicalCount,
        historicalSeconds,
        historicalRate,
        endpointNorm,
        closure,
        firstPastClosure,
        countThroughClosure: counts.get(closure)
      },
      build: 'fc52edce6f48d312220f1f4082fc17dee332be56',
      gpu: 'RTX 4090',
      rowsSha256: hash(summary),
      comparison:
          'Distinct octant primes in a full shell per engine second, divided by generated primes per reported second for historical origin enumeration. Different tasks and machines.',
      range: {
        rate: [Math.min(...rates), Math.max(...rates)],
        ratio: [Math.min(...ratios), Math.max(...ratios)]
      },
      observations
    },
    null, 2));
