// Independent bounded check: enumerate all lattice points first, not the
// proposed vertical-section formula or the production endpoint-trimming code.
// A falsification aid for the cover argument, not a proof or a CUDA test.
import assert from 'node:assert/strict';

const counts = {cases: 0, points: 0, directedEdges: 0, carriers: 0, closedBoundaryPoints: 0};
const key = (i, j) => `${i},${j}`;
const inBox = (p, t, S, C) => p[0] >= t[0] * S - C && p[0] <= (t[0] + 1) * S + C && p[1] >= t[1] * S - C && p[1] <= (t[1] + 1) * S + C;

for (const S of [3, 4, 8]) for (const K of [1, 4]) {
  const C = Math.floor(Math.sqrt(K));
  if (2 * C >= S) continue;
  for (const rin of [1, 2, 7, 16, 31]) for (const extra of [0, 1, 4]) {
    const rout = rin + Math.floor(S * Math.sqrt(2) + 2 * Math.sqrt(K)) + 1 + extra;
    const points = [];
    const occupied = new Set();
    const tiles = new Map();
    for (let a = 0; a <= rout; a++) for (let b = a; b <= rout; b++) {
      const n = a * a + b * b;
      if (n < rin * rin || n > rout * rout) continue;
      const p = [a, b];
      points.push(p);
      occupied.add(key(a, b));
      // Exact closed-square ownership, including all boundary duplicates.
      for (let i = Math.max(0, Math.ceil(a / S) - 1); i <= Math.floor(a / S); i++)
        for (let j = Math.max(0, Math.ceil(b / S) - 1); j <= Math.floor(b / S); j++)
          tiles.set(key(i, j), [i, j]);
      if (a % S === 0 || b % S === 0) counts.closedBoundaryPoints++;
    }
    const tileList = [...tiles.values()];
    const rows = new Map();
    for (const [i, j] of tileList) {
      if (!rows.has(i)) rows.set(i, []);
      rows.get(i).push(j);
    }
    for (const [i, js] of rows) {
      js.sort((a, b) => a - b);
      assert.equal(js.length, js.at(-1) - js[0] + 1, 'tower has an inactive interior row');
      if (rows.has(i + 1)) assert(js.some(j => rows.get(i + 1).includes(j)), 'adjacent towers have no common active row');
    }
    const offsets = [];
    for (let a = -C; a <= C; a++) for (let b = -C; b <= C; b++)
      if (a * a + b * b > 0 && a * a + b * b <= K) offsets.push([a, b]);
    for (const p of points) {
      const owners = tileList.filter(t => inBox(p, t, S, 0));
      assert(owners.length > 0);
      const carriers = tileList.filter(t => inBox(p, t, S, C));
      // All copies of the same vertex must communicate by face matches
      // whose two halo graphs actually contain that vertex.
      const remaining = new Set(carriers.map(t => key(...t)));
      const queue = [carriers[0]];
      remaining.delete(key(...carriers[0]));
      for (let n = 0; n < queue.length; n++) {
        const [i, j] = queue[n];
        for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
          const k = key(i + di, j + dj);
          if (remaining.delete(k)) queue.push([i + di, j + dj]);
        }
      }
      assert.equal(remaining.size, 0, 'copies of a vertex cannot be transported by face matches');
      counts.carriers += carriers.length;
      for (const [da, db] of offsets) {
        const q = [p[0] + da, p[1] + db];
        if (!occupied.has(key(...q))) continue;
        assert(owners.every(t => inBox(q, t, S, C)), 'a permitted edge escapes an owning tile halo');
        counts.directedEdges++;
      }
    }
    counts.points += points.length;
    counts.cases++;
  }
}
console.log(JSON.stringify({status: 'PASS', ...counts, scope: 'bounded exhaustive lattice-cover checks; not a general proof, primality test, production-grid rerun or campaign certificate'}, null, 2));
