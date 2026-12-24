// Start with the occupied octant. The question about distance uses coordinates.
// The question about the existence of a crossing sends only the letters.
function crossing(tiles) {
  const sites=[...new Map(tiles.flatMap(t=>t.points).map(p=>[address(p.x,p.y),p])).values()];
  const queue=sites.filter(p=>p.mark===1), comeFrom=new Map(queue.map(p=>[p,null]));
  let first;
  for(const p of queue){
    if(p.mark===2 && !first) first=p;
    for(const q of sites) if(!comeFrom.has(q) && linked(p,q)) {
      queue.push(q);
      comeFrom.set(q,p);
    }
  }
  const path=[];
  for(let p=first;p;p=comeFrom.get(p)) path.unshift([p.x,p.y]);
  return {sites:sites.map(({x,y})=>[x,y]).sort((p,q)=>p[1]-q[1]||p[0]-q[0]),path};
}
function experiment(pin) {
  const tiles=farms(46,58,pin);
  const letters=mail(tiles);
  const yes=sweep(letters).at(-1).yes;
  const {sites,path}=crossing(tiles);
  if(yes!==Boolean(path.length)) throw Error('answer mismatch');
  return {tiles,letters,sites,path,yes};
}
function changes(a,b) {
  if(a.letters.length!==b.letters.length) throw Error('different jobs');
  return a.letters.map(({i,j,letter},n)=>{
    const q=b.letters[n];
    if(q.i!==i||q.j!==j||q.letter.length!==letter.length) throw Error('different addresses');
    return [...letter.keys()].filter(k=>letter[k]!==q.letter[k]);
  });
}
