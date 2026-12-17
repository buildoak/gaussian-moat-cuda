/**
 * Recheck Table 3 of John Tinsman, "Exact Gaussian Moat Points to K = 40
 * with Verifiable Certificates Using Adaptive Corridors", v1.
 * https://doi.org/10.20944/preprints202612.0779.v1
 * https://doi.org/10.5281/zenodo.24600452
 *
 * Run node endpoint-audit.mjs for JSON, including tests on deliberately
 * altered inputs. Uses only Node.js built-ins. All norms and rounding
 * comparisons use integers. The K=4 example shows why a successful local
 * check cannot prove reachability or global maximality.
 */
import assert from 'node:assert/strict';

const points = [
  // K, real and imaginary parts, radius rounded in thousandths.
  [34, 24023000n, 3587889n, 24289451959n],
  [36, 58086090n, 33129139n, 66869527457n],
  [40, 825296609n, 125815370n, 834831719663n],
];

function modPow(a, e, n) {
  let r = 1n;
  while (e > 0n) {
    if (e & 1n) r = r * a % n;
    a = a * a % n;
    e >>= 1n;
  }
  return r;
}

// These n-1 have easy divisors. Any remaining factor must itself pass the
// recursive check. A failure to factor or find a witness halts the audit.
function factors(m) {
  const fs = [];
  for (let p = 2n; p*p <= m && p <= 100_000n; ++p) {
    while (m % p === 0n) {
      fs.push(p);
      m /= p;
    }
  }
  if (m > 1n) fs.push(m);
  return fs;
}

// A unit mod n of exact order n-1 forces phi(n) >= n-1, hence n prime.
// Any proper divisor of n-1 divides (n-1)/q for some prime q dividing n-1.
const proved = new Set([2n]);
function provePrime(n) {
  assert(n >= 2n);
  if (proved.has(n)) return;
  const fs = factors(n - 1n);
  assert.equal(fs.reduce((a, b) => a*b, 1n), n-1n);
  const qs = [...new Set(fs)];
  for (const q of qs) provePrime(q);
  for (let a = 2n; a < n && a <= 1000n; ++a) {
    if (modPow(a, n-1n, n) !== 1n) break;
    if (qs.every(q => modPow(a, (n-1n)/q, n) !== 1n)) {
      proved.add(n);
      return;
    }
  }
  assert.fail('could not prove primality of ' + n);
}

function norm(x, y) {
  assert(x > 0n && y > 0n, 'only positive off-axis points here');
  return x*x + y*y;
}

// Test all displacements, including those ruled out by parity.
// Base-2 Fermat failure certifies compositeness for these norms > 2.
function checkOutward(k, x, y) {
  assert(Number.isSafeInteger(k) && 0 < k && k <= 40);
  const n = norm(x, y);
  provePrime(n);
  let count = 0;
  for (let i = -k; i <= k; ++i) {
    for (let j = -k; j <= k; ++j) {
      if (i*i + j*j > k) continue;
      const m = norm(x + BigInt(i), y + BigInt(j));
      if (m <= n) continue;
      assert(m > 2n);
      assert.notEqual(modPow(2n, m-1n, m), 1n, 'undecided outward norm ' + m);
      ++count;
    }
  }
  return count;
}

function audit([k, x, y, r]) {
  const n = norm(x, y);
  const count = checkOutward(k, x, y);
  // sqrt(n)*1000 is strictly between r-1/2 and r+1/2.
  assert(r > 0n && (2n*r - 1n)**2n < 4_000_000n*n &&
         4_000_000n*n < (2n*r + 1n)**2n, 'wrong rounding');
  return {k, x:String(x), y:String(y), norm:String(n), normPrime:true,
          radius:r/1000n + '.' + String(r%1000n).padStart(3, '0'),
          outwardMovesChecked:count, outwardPrimeNeighbors:0};
}

// For K=4, 10+9i cannot step farther out in one jump. It belongs to the
// component of 1+i, yet the same component contains the farther 12+7i.
const prefix = [[1n,1n], [2n,1n], [3n,2n], [5n,2n], [5n,4n], [6n,5n], [8n,5n],
                [8n,7n], [10n,7n]];
const local = [10n,9n], farther = [12n,7n];
function checkExamplePath(path) {
  assert.deepEqual(path[0], [1n,1n]);
  for (const [i, [x,y]] of path.entries()) {
    provePrime(norm(x,y));
    if (i === 0) continue;
    const [a,b] = path[i-1];
    const d2 = (x-a)**2n + (y-b)**2n;
    assert(0n < d2 && d2 <= 4n, 'illegal step');
  }
}

const endpoints = points.map(audit);
for (const end of [local, farther]) checkExamplePath([...prefix, end]);
assert(norm(...local) < norm(...farther));
const counterexample = {
  k:4, local:'10+9i', localNorm:String(norm(...local)),
  outwardMovesChecked:checkOutward(4, ...local), outwardPrimeNeighbors:0,
  farther:'12+7i', fartherNorm:String(norm(...farther)),
  bothReachedFromSeed:true
};

const rejected = [];
for (const [test, run, error] of [
  ['wrong rounding', () => audit([40,825296609n,125815370n,834831719662n]), /wrong rounding/],
  ['composite norm', () => audit([36,58086090n,33129138n,66869527457n]), /could not prove primality/],
  ['prime farther out', () => checkOutward(4, 10n, 7n), /undecided outward norm/],
  ['long jump', () => checkExamplePath([[1n,1n],[3n,2n]]), /illegal step/],
  ['zero jump', () => checkExamplePath([[1n,1n],[1n,1n]]), /illegal step/],
]) {
  assert.throws(run, error);
  rejected.push(test);
}

console.log(JSON.stringify({
  source:'10.20944/preprints202612.0779.v1', table:3,
  scope:'Endpoint arithmetic, rounding and strictly outward single steps only',
  sourcePathsChecked:false, upperCertificatesChecked:false,
  endpoints, counterexample, rejected
}, null, 2));
