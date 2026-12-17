// The two examples in TileOp.FourLoss. Every search starts from scratch.
// All membership, distance and band tests use integer arithmetic.
export function search(R, edited) {
  if (R !== 47 && R !== 48) throw new Error('Choose 47 or 48');
  const prime = n => {
    if (n < 2) return false;
    for (let d = 2; d*d <= n; ++d) if (n % d === 0) return false;
    return true;
  };
  const sites = [], edges = [];
  for (let x = 0; x <= R; ++x) for (let y = x; y <= R; ++y) {
    const n = x*x + y*y;
    if (n < 35**2 || n > R*R) continue;
    const extra = x === 19 && y === 42 && R === 48 && edited;
    if (!extra && !(x ? prime(n) : y % 4 === 3 && prime(y))) continue;
    const b = {x, y, extra, start: n <= 37**2, finish: n >= (R-2)**2, adj: []};
    for (const a of sites) {
      if ((x-a.x)**2 + (y-a.y)**2 > 4) continue;
      // Sites are enumerated with increasing y for each x. Cut both directions.
      if (edited && R === 47 && a.x === 17 && a.y === 40 && x === 17 && y === 42) continue;
      a.adj.push(b);
      b.adj.push(a);
      edges.push([a,b]);
    }
    sites.push(b);
  }
  const starts = sites.filter(p => p.start);
  const reached = new Set(starts);
  // A Set iterator also visits each item appended while the loop runs.
  for (const p of reached) for (const q of p.adj) reached.add(q);
  const finishes = sites.filter(p => p.finish && !p.extra);
  const arrived = finishes.filter(p => reached.has(p));
  return {R, edited, sites, edges, reached, starts, finishes, arrived};
}
