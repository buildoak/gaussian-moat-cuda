// Independent bounded challenge to Section 4's transport proof.
// No production or writer-model imports. Run from any directory with Node.
// The exhaustive fixture is arbitrary lattice occupancy, not Gaussian-prime data.
import assert from 'node:assert/strict';
import fs from 'node:fs';

const S = 5, C = 1, K = 1, inner = 1, outer = 25;
const points = [];
for (let a = 3; a <= 6; ++a) for (let b = 8; b <= 11; ++b) points.push([a,b]);
const sq = p => p[0]*p[0]+p[1]*p[1];
const dist = (p,q) => (p[0]-q[0])**2+(p[1]-q[1])**2;
const inRegion = ([a,b]) => 0 <= a && a <= b && inner**2 <= a*a+b*b && a*a+b*b <= outer**2;
assert(points.every(inRegion));
assert(2*C < S && outer-inner > S*Math.sqrt(2)+2*Math.sqrt(K));
const bitIndices = bits => {
  const out=[];
  while(bits) { const bit=bits&-bits; out.push(31-Math.clz32(bit)); bits^=bit; }
  return out;
};
const neighbours=points.map((p,j)=>points.reduce((bits,q,k)=>bits|(j!==k&&dist(p,q)<=K?1<<k:0),0));

// Global and local components use graph traversal of point adjacency.
function components(bits) {
  const groups=[];
  while(bits) {
    let group=bits&-bits, pending=group;
    bits^=group;
    while(pending) {
      const bit=pending&-pending, at=31-Math.clz32(bit);
      pending^=bit;
      const fresh=neighbours[at]&bits;
      bits^=fresh; group|=fresh; pending|=fresh;
    }
    groups.push(group);
  }
  return groups;
}

// Determine activity directly by scanning closed proper squares; no section formula.
const tiles=[];
for(let i=0;i<=Math.floor(outer/S);++i) for(let j=0;j<=Math.floor(outer/S);++j) {
  let active=false;
  for(let a=i*S;a<=(i+1)*S&&!active;++a) for(let b=j*S;b<=(j+1)*S;++b) {
    if(inRegion([a,b])) {active=true;break;}
  }
  if(!active) continue;
  const contains=(p,pad)=>i*S-pad<=p[0]&&p[0]<=(i+1)*S+pad&&j*S-pad<=p[1]&&p[1]<=(j+1)*S+pad;
  const halo=points.reduce((bits,p,k)=>bits|(contains(p,C)?1<<k:0),0);
  const strips=[
    p=>Math.abs(p[1]-j*S)<=C,
    p=>Math.abs(p[1]-(j+1)*S)<=C,
    p=>Math.abs(p[0]-i*S)<=C,
    p=>Math.abs(p[0]-(i+1)*S)<=C,
  ].map(pred=>points.reduce((bits,p,k)=>bits|((halo&(1<<k))&&pred(p)?1<<k:0),0));
  tiles.push({i,j,contains,halo,strips});
}
const byTile=new Map(tiles.map((t,k)=>[`${t.i},${t.j}`,k]));
const seams=[];
for(let k=0;k<tiles.length;++k) {
  const t=tiles[k];
  for(const [di,dj,f,g] of [[1,0,3,2],[0,1,1,0]]) {
    const other=byTile.get(`${t.i+di},${t.j+dj}`);
    if(other!==undefined) seams.push([k,other,f,g]);
  }
}
let cornerCarriers=0;
for(const p of tiles) for(const q of tiles) {
  if(q.i!==p.i+1||Math.abs(q.j-p.j)!==1) continue;
  const overlap=p.halo&q.halo;
  if(!overlap) continue;
  const candidates=[byTile.get(`${p.i},${q.j}`),byTile.get(`${q.i},${p.j}`)].filter(k=>k!==undefined);
  assert(candidates.length);
  for(const k of candidates) {
    const r=tiles[k];
    assert.equal(overlap&r.halo,overlap);
    const fp=p.i===r.i?(p.j<r.j?0:1):(p.i<r.i?2:3);
    const fq=q.i===r.i?(q.j<r.j?0:1):(q.i<r.i?2:3);
    assert.equal(overlap&r.strips[fp]&r.strips[fq],overlap);
    ++cornerCarriers;
  }
}

// Ports are ordered by an actual representative point, using independent face keys.
function ports(bits,t,face) {
  return components(bits).map(members=>{
    const keys=bitIndices(members).map(k=>{
      const [a,b]=points[k], horizontal=face<2;
      return [horizontal?a-t.i*S:b-t.j*S,
        face===0?b-t.j*S:face===1?b-(t.j+1)*S:face===2?a-t.i*S:a-(t.i+1)*S,k];
    }).sort((p,q)=>p[0]-q[0]||p[1]-q[1]);
    return {members,key:keys[0]};
  }).sort((p,q)=>p.key[0]-q.key[0]||p.key[1]-q.key[1]);
}

const counts={occupancySubsets:0,representedNodes:0,sharedPortMatches:0,
  portlessComponents:0,nontrivialPorts:0,multiplePortsInHaloGroup:0,
  duplicatedVertexOccurrences:0,cornerCarriers,foldPairs:0,
  radialPrefixes:0,barrierHits:0,nonmonotoneHits:0,equalityHits:0};
for(let occupied=0;occupied<1<<points.length;++occupied) {
  const global=components(occupied), globalAt=new Int16Array(points.length).fill(-1);
  global.forEach((g,k)=>bitIndices(g).forEach(p=>globalAt[p]=k));
  const records=[],nodes=[],parent=[];
  const find=n=>{while(parent[n]!==n) {parent[n]=parent[parent[n]];n=parent[n];}return n;};
  const join=(a,b)=>{a=find(a);b=find(b);if(a!==b)parent[b]=a;};
  const occurrences=new Int16Array(points.length);
  for(const t of tiles) {
    const local=components(t.halo&occupied), pointNode=new Int16Array(points.length).fill(-1);
    const lists=t.strips.map((strip,f)=>ports(strip&occupied,t,f));
    const visible=t.strips.reduce((bits,s)=>bits|s,0);
    for(const group of local) {
      const members=bitIndices(group);
      if(!(group&visible)) {
        assert.equal(group,global[globalAt[members[0]]]);
        assert(members.every(p=>t.contains(points[p],0)));
        ++counts.portlessComponents;
        continue;
      }
      const id=nodes.length;
      nodes.push({group,global:globalAt[members[0]]});parent.push(id);
      members.forEach(p=>{pointNode[p]=id;++occurrences[p];});
    }
    const perNode=new Map();
    for(const list of lists) for(const port of list) {
      const members=bitIndices(port.members);
      port.node=pointNode[members[0]];
      assert(port.node>=0&&members.every(p=>pointNode[p]===port.node));
      if(members.length>1)++counts.nontrivialPorts;
      perNode.set(port.node,(perNode.get(port.node)||0)+1);
    }
    for(const n of perNode.values())if(n>1)++counts.multiplePortsInHaloGroup;
    records.push(lists);
  }
  for(const [a,b,f,g] of seams) {
    const left=records[a][f],right=records[b][g];
    assert.equal(left.length,right.length);
    for(let k=0;k<left.length;++k) {
      assert.equal(left[k].members,right[k].members);
      assert.deepEqual(left[k].key.slice(0,2),right[k].key.slice(0,2));
      join(left[k].node,right[k].node);++counts.sharedPortMatches;
    }
  }
  // Two inverse partial maps establish all pairwise equivalences for represented nodes.
  const globalToReport=new Map(),reportToGlobal=new Map();
  nodes.forEach((n,k)=>{
    const root=find(k);
    if(globalToReport.has(n.global))assert.equal(globalToReport.get(n.global),root);
    else globalToReport.set(n.global,root);
    if(reportToGlobal.has(root))assert.equal(reportToGlobal.get(root),n.global);
    else reportToGlobal.set(root,n.global);
    assert(bitIndices(n.group).every(p=>globalAt[p]===n.global));
  });
  for(const n of occurrences)if(n>1)counts.duplicatedVertexOccurrences+=n-1;
  counts.representedNodes+=nodes.length;++counts.occupancySubsets;
}

const fold=([a,b])=>[Math.min(Math.abs(a),Math.abs(b)),Math.max(Math.abs(a),Math.abs(b))];
for(let a=-12;a<=12;++a)for(let b=-12;b<=12;++b)
for(let c=-12;c<=12;++c)for(let e=-12;e<=12;++e) {
  const p=[a,b],q=[c,e];
  assert.equal(sq(fold(p)),sq(p));
  assert(dist(fold(p),fold(q))<=dist(p,q));++counts.foldPairs;
}

// Radial-only routes test the extraction logic, not the existence of prime paths.
const d=2,rin=3,rout=10,B=rout-d;
function routes(seq,left) {
  ++counts.radialPrefixes;
  const last=seq.at(-1);
  if(last>=B) {
    const t=seq.length-1;
    let s=0;for(let k=0;k<t;++k)if(seq[k]<rin)s=k;
    assert(s+1<t&&rin<=seq[s+1]&&seq[s+1]<rin+d);
    assert(B<=last&&last<rout);
    assert(seq.slice(s+1).every(r=>rin<=r&&r<rout));
    ++counts.barrierHits;
    if(last===B)++counts.equalityHits;
    if(seq.some((r,k)=>k&&r<seq[k-1]))++counts.nonmonotoneHits;
    return;
  }
  if(!left)return;
  for(let next=Math.max(0,last-d);next<=last+d;++next)routes([...seq,next],left-1);
}
routes([0],8);
assert(counts.nonmonotoneHits&&counts.equalityHits&&counts.portlessComponents);

// The optimized squared inner test must not be applied below its stated domain.
const R=1n,jump=36n,n=9n;
assert(3<=Number(R)+Math.sqrt(Number(jump))); // Gaussian prime 3i lies in I.
assert((n-R*R-jump)**2n>4n*R*R*jump); // The unsupported squared test rejects it.

const result={status:'PASS',fixture:{S,C,K,inner,outer,points,activeTiles:tiles.length},counts,
  nearOriginDomainCounterexample:{K:36,Rin:1,prime:[0,3],radialInner:true,squaredTest:false},
  scope:'Exhaustive occupancy of one 16-site corner fixture; exact integer arithmetic at these bounded values. Independent proof corroboration, not a general proof, CUDA run or campaign certification.'};
const output=process.argv.find(a=>a.startsWith('--output='));
if(output)fs.writeFileSync(output.slice(9),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result,null,2));
