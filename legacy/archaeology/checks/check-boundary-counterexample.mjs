// Independent small-integer counterexample, not a CUDA or campaign test.
import assert from 'node:assert/strict';

const K = 36, inner = 1000, outer = 2000;
const point = [322, 953];
const prime = n => {
  if (n < 2) return false;
  for (let d = 2; d * d <= n; ++d) if (n % d === 0) return false;
  return true;
};
const gaussianPrimeNorm = n => {
  const r = Math.floor(Math.sqrt(n));
  return (prime(n) && (n === 2 || n % 4 === 1)) ||
    (r * r === n && prime(r) && r % 4 === 3);
};

const norm = point[0] ** 2 + point[1] ** 2;
let minimumReachableNorm = Infinity, bestOffset, offsetCount = 0;
for (let da = -6; da <= 6; ++da) for (let db = -6; db <= 6; ++db) {
  if (da * da + db * db > K) continue;
  ++offsetCount;
  const q = (point[0] + da) ** 2 + (point[1] + db) ** 2;
  if (q < minimumReachableNorm) {
    minimumReachableNorm = q;
    bestOffset = [da, db];
  }
}

// For these radii the defining BZ intervals have width < 2.
// Eight extra integer norms on each side more than cover them.
const innerBadZone = [], outerBadZone = [];
for (let n = (inner + 6) ** 2 - 8; n <= (inner + 6) ** 2; ++n) {
  const base = BigInt(inner * inner - 1 + K), x = BigInt(n) - base;
  if (x > 0n && x * x > 4n * BigInt(K) * BigInt(inner * inner - 1))
    innerBadZone.push(n);
}
for (let n = (outer - 6) ** 2; n <= (outer - 6) ** 2 + 8; ++n) {
  const base = BigInt(outer * outer + 1 + K), x = base - BigInt(n);
  if (x > 0n && x * x > 4n * BigInt(K) * BigInt(outer * outer + 1))
    outerBadZone.push(n);
}

assert(prime(norm));
assert(norm >= inner ** 2 && norm <= (inner + 6) ** 2);
assert(minimumReachableNorm > inner ** 2);
assert.deepEqual(innerBadZone, [1012035, 1012036]);
assert.deepEqual(outerBadZone, [3976036]);
assert([...innerBadZone, ...outerBadZone].every(n => !gaussianPrimeNorm(n)));

console.log(JSON.stringify({
  K, inner, outer, point, norm, gaussianPrime: true,
  inRadialInnerCollar: true, hasInnerLatticeWitness: false,
  offsetCount, bestOffset, minimumReachableNorm,
  innerBadZone, outerBadZone, badZonesPrimeFree: true,
  conclusion: 'BZ-clean does not imply radial/lattice-witness collar equality',
  scope: 'Counterexample to supporting canon; not a false-moat campaign',
}, null, 2));
