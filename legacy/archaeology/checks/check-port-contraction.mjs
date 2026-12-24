import assert from 'node:assert/strict';
// Independent port-vertex BFS versus host group-node union-find. Synthetic reports
// deliberately include repeated labels on different faces, cycles, exposed ports,
// empty tiles and stored marked portless groups. No geometry/primality is inferred.
let seed=0x23a57a; const rnd=n=>{seed^=seed<<13;seed^=seed>>>17;seed^=seed<<5;seed>>>=0;return Math.floor(seed/0x100000000*n);};
const uniqueFixtures=new Set;
const counts={cases:0,prefixes:0,portVertices:0,hostVertices:0,pairComparisons:0,componentFlagChecks:0,omittedMarkedGroups:0};
class UF{
  constructor(n){this.p=Array.from({length:n},(_,i)=>i);}
  find(i){while(this.p[i]!==i)i=this.p[i];return i;}
  join(a,b){a=this.find(a);b=this.find(b);if(a!==b)this.p[b]=a;}
}
for(let trial=0;trial<512;trial++){
  const cols=3,rows=2,tiles=[];
  for(let i=0;i<cols;i++)for(let j=0;j<rows;j++){
    const faces=Array.from({length:4},()=>Array.from({length:rnd(4)},()=>1+rnd(4)));
    tiles.push({i,j,faces,flags:Array.from({length:6},()=>rnd(4))});
  }
  const at=(i,j)=>tiles.find(t=>t.i===i&&t.j===j);
  for(const t of tiles){
    if(t.i+1<cols){const next=at(t.i+1,t.j);next.faces[2]=Array.from({length:t.faces[3].length},()=>1+rnd(4));}
    if(t.j+1<rows){const next=at(t.i,t.j+1);next.faces[0]=Array.from({length:t.faces[1].length},()=>1+rnd(4));}
    t.flags[5]=1+(trial%2); // Stored, marked, but deliberately not port-referenced.
  }
  if(trial===0)for(const t of tiles)t.faces=[[],[],[],[]];
  uniqueFixtures.add(JSON.stringify(tiles));
  for(let cut=0;cut<cols;cut++){
    const included=tiles.filter(t=>t.i<=cut),ports=[],hosts=[],hostId=new Map;
    const tileKey=t=>`${t.i},${t.j}`;
    for(const t of included)for(let f=0;f<4;f++)for(let k=0;k<t.faces[f].length;k++){
      const g=t.faces[f][k],key=`${tileKey(t)}:${g}`;
      if(!hostId.has(key)){hostId.set(key,hosts.length);hosts.push({tile:t,g,bits:t.flags[g]});}
      ports.push({tile:t,f,k,g,bits:t.flags[g],host:hostId.get(key)});
    }
    for(const t of included){assert(!hostId.has(`${tileKey(t)}:5`));counts.omittedMarkedGroups++;}
    const adj=Array.from({length:ports.length},()=>[]),uf=new UF(hosts.length);
    const connect=(a,b)=>{adj[a].push(b);adj[b].push(a);};
    // The reference graph explicitly contains every within-tile same-group edge.
    for(let a=0;a<ports.length;a++)for(let b=0;b<a;b++)if(ports[a].tile===ports[b].tile&&ports[a].g===ports[b].g)connect(a,b);
    // Bridges are reconstructed from tile/face/ordinal identities, not from labels.
    for(let a=0;a<ports.length;a++){
      const p=ports[a]; if(p.f!==1&&p.f!==3)continue;
      const i=p.tile.i+(p.f===3?1:0),j=p.tile.j+(p.f===1?1:0),face=p.f===3?2:0;
      const b=ports.findIndex(q=>q.tile.i===i&&q.tile.j===j&&q.f===face&&q.k===p.k);
      if(b>=0){connect(a,b);uf.join(p.host,ports[b].host);}
    }
    const component=Array(ports.length).fill(-1),flags=[];
    for(let p=0;p<ports.length;p++)if(component[p]<0){
      const c=flags.length,queue=[p];component[p]=c;let bits=0;
      for(let n=0;n<queue.length;n++){const a=queue[n];bits|=ports[a].bits;for(const b of adj[a])if(component[b]<0){component[b]=c;queue.push(b);}}
      flags.push(bits);
    }
    const hostFlags=new Map;
    hosts.forEach((h,i)=>{const rootId=uf.find(i);hostFlags.set(rootId,(hostFlags.get(rootId)||0)|h.bits);});
    for(let a=0;a<ports.length;a++){
      assert.equal(flags[component[a]],hostFlags.get(uf.find(ports[a].host)));counts.componentFlagChecks++;
      for(let b=0;b<a;b++){assert.equal(component[a]===component[b],uf.find(ports[a].host)===uf.find(ports[b].host));counts.pairComparisons++;}
    }
    assert.equal(flags.some(x=>x===3),[...hostFlags.values()].some(x=>x===3));
    counts.prefixes++;counts.portVertices+=ports.length;counts.hostVertices+=hosts.length;
  }
  counts.cases++;
}
assert.equal(uniqueFixtures.size,512);
console.log({status:'PASS',...counts});
