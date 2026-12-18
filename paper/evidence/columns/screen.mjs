// A column for each way into U, a row for each way out of V.
// Start at the compulsory jump and go outwards. In this order, the
// penultimate landing on the left leg and the first on the right give
// simple bands of colour on the display.
export function screenOfWalks(layers){
  const near=([x,y],[u,v])=>(x-u)**2+(y-v)**2<=40;
  function extend(i,end,route,all){
    if(i===end){all.push(route);return}
    const j=i+Math.sign(end-i);
    for(const p of layers[j])if(near(p,route.at(-1)))extend(j,end,[...route,p],all);
  }
  const left=[],right=[];
  extend(29,0,layers[29],left);
  extend(30,49,layers[30],right);
  left.forEach(row=>row.reverse());
  if(left.length!==640||right.length!==480)throw new Error('The screen does not fit.');
  function bands(t){
    const vertical=t<=29;
    const rows=vertical?left:right, out=[];
    for(const row of rows){
      const p=row[vertical?t:t-30];
      const index=layers[t].indexOf(p);
      if(index<0)throw new Error('Missing landing.');
      if(out.at(-1)?.index===index)out.at(-1).length++;
      else out.push({index,length:1});
    }
    return out;
  }
  const color=(t,k)=>t===29?'#24696f':t===30?'#a14128':['#1b6893','#e1a043','#19806f'][k];
  return {left,right,bands,color};
}
