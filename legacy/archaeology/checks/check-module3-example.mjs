// Abstract graph storyboard for the light Section 3 draft.
// Not Gaussian-prime coordinates, a geometric tile fixture, or campaign evidence.
import assert from 'node:assert/strict';

const tileGraphs = {
  A: { vertices: ['I', 's1', 's2', 't'], edges: [['I', 's1'], ['s2', 't']] },
  B: { vertices: ['s1', 'b', 's2'], edges: [['s1', 'b'], ['b', 's2']] },
  C: { vertices: ['t', 'O'], edges: [['t', 'O']] },
};

function reachable(vertices, edges, start) {
  const adjacency = new Map(vertices.map(v => [v, []]));
  for (const [a, b] of edges) {
    adjacency.get(a).push(b);
    adjacency.get(b).push(a);
  }
  const seen = new Set([start]);
  for (const v of seen) for (const w of adjacency.get(v)) seen.add(w);
  return seen;
}

// Independently check the labels that the draft's tables will display.
const groups = {
  A: { alpha: ['I', 's1'], beta: ['s2', 't'] },
  B: { delta: ['s1', 'b', 's2'] },
  C: { gamma: ['t', 'O'] },
};
for (const [name, graph] of Object.entries(tileGraphs)) {
  const partition = Object.values(groups[name]);
  assert.deepEqual(new Set(partition.flat()), new Set(graph.vertices));
  for (const members of partition) {
    assert.deepEqual(reachable(graph.vertices, graph.edges, members[0]), new Set(members));
  }
}

// The shared strip contains s1 and s2 but no connection between them.
const stripVertices = ['s1', 's2'];
const stripEdges = tileGraphs.B.edges.filter(e => e.every(v => stripVertices.includes(v)));
assert.deepEqual(reachable(stripVertices, stripEdges, 's1'), new Set(['s1']));

// This is the group-level graph implemented by the matching port ordinals.
const summaryNodes = ['A:alpha', 'A:beta', 'B:delta', 'C:gamma'];
const bridges = [
  ['A:alpha', 'B:delta'], // right[1] <-> left[1]
  ['A:beta', 'B:delta'],  // right[2] <-> left[2]
  ['A:beta', 'C:gamma'],  // top[1] <-> bottom[1]
];
const fullVertices = [...new Set(Object.values(tileGraphs).flatMap(g => g.vertices))];
const fullEdges = Object.values(tileGraphs).flatMap(g => g.edges);
assert(reachable(fullVertices, fullEdges, 'I').has('O'));
assert(reachable(summaryNodes, bridges, 'A:alpha').has('C:gamma'));
assert(!reachable(tileGraphs.A.vertices, tileGraphs.A.edges, 'I').has('t'));

// After A+B, A's two originally distinct groups have joined through B.
assert(reachable(summaryNodes.slice(0, 3), bridges.slice(0, 2), 'A:alpha').has('A:beta'));
const route = ['I', 's1', 'b', 's2', 't', 'O'];
for (let i = 1; i < route.length; i++) {
  assert(fullEdges.some(([a, b]) =>
    (a === route[i - 1] && b === route[i]) || (b === route[i - 1] && a === route[i])));
}
console.log(JSON.stringify({
  kind: 'abstract graph only',
  localPartitions: 'PASS', sharedStripPorts: 'PASS',
  leaveAndReenterA: 'PASS', stitchedCrossing: 'PASS', route,
}, null, 2));
