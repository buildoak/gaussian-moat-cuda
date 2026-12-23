'use strict';
// An undirected graph on two contacts, x and y, and two terminals, s and t.
// All 64 graphs are small enough to tabulate before opening the page.
const V=['s','t','x','y'];
const E=[[0,2],[1,2],[0,3],[1,3],[2,3],[0,1]];
const names=E.map(([a,b])=>V[a]+'–'+V[b]);
const graphs=Array.from({length:64},(_,g)=>g);
const has=(g,j)=>(g&(1<<j))!==0;
const joins=g=>names.filter((_,j)=>has(g,j));
function partition(g){
  let groups=[0,1,2,3];
  E.forEach(([a,b],j)=>{
    if(!has(g,j))return;
    const u=groups[a], v=groups[b];
    groups=groups.map(r=>r===u||r===v?Math.min(u,v):r);
  });
  return groups;
}
const parts=graphs.map(partition);
const crossing=g=>parts[g][0]===parts[g][1];
const code=g=>crossing(g)?'0000':parts[g].join('');
const allCodes=[...new Set(graphs.map(code))].sort();
const answers=graphs.map(g=>graphs.map(add=>crossing(g|add)));
function distinguish(a,b){
  return graphs.filter(w=>answers[a][w]!==answers[b][w])
    .sort((x,y)=>joins(x).length-joins(y).length||x-y);
}
const cases=[
  [16,0,'One lost connection','Only the left collector remembers that x and y are joined. Can the impala get from s to t in just one drawing?'],
  [21,5,'Two inner marks','Both x and y already touch the inner terminal s. Does the old connection between x and y make any difference?'],
  [1,2,'One changed mark','A contact has changed from an inner mark to an outer one. Can a single new join tell these histories apart?'],
  [25,3,'Two crossings','Different walks already connect the terminals. Could any further joins undo one of the crossings?']
];
function picture(old,extra,letter){
  const xy=[[54,117],[366,117],[210,36],[210,198]];
  const label=g=>joins(g).join(', ')||'none';
  const line=(j,stroke,width,dash='')=>{
    const [a,b]=E[j], [x,y]=xy[a], [u,v]=xy[b];
    return '<line x1="'+x+'" y1="'+y+'" x2="'+u+'" y2="'+v+'" stroke="'+stroke+'" stroke-width="'+width+'" stroke-linecap="round" stroke-dasharray="'+(dash||'none')+'"/>';
  };
  const verdict=crossing(old|extra)?'Connected':'Separate';
  let out='<svg viewBox="0 0 420 234" role="img" aria-labelledby="title'+letter+' description'+letter+'" xmlns="http://www.w3.org/2000/svg">'+
    '<title id="title'+letter+'">Graph '+letter+'. '+verdict+'.</title><desc id="description'+letter+'">Old joins '+label(old)+'. New joins '+label(extra)+'.</desc>';
  for(let j=0;j<6;j++)if(!has(old|extra,j))out+=line(j,'#d8e3e4',1.7,'2 8');
  for(let j=0;j<6;j++){
    if(j===5&&has(old|extra,4)&&has(old|extra,5))out+=line(j,'#fcfdfc',14);
    if(has(old,j))out+=line(j,'#162f43',6.5);
    if(has(extra,j))out+=line(j,'#b44a22',has(old,j)?3.5:6.5,'10 8');
  }
  xy.forEach(([x,y],i)=>{
    const color=['#086d60','#2f5995','#152f44','#152f44'][i];
    out+='<circle cx="'+x+'" cy="'+y+'" r="25" stroke="'+color+'" stroke-width="3" fill="'+(i<2?color:'#ffffff')+'"/>'+
      '<text x="'+x+'" y="'+(y+8)+'" fill="'+(i<2?'#fff':color)+'" text-anchor="middle" font-family="Georgia, serif" font-size="31" font-style="italic">'+V[i]+'</text>';
  });
  return out+'</svg>';
}
function buttons(name,g){
  return names.map((v,j)=>'<button type="button" data-side="'+name+'" data-join="'+j+'" aria-pressed="'+has(g,j)+'" aria-label="Toggle '+v+'">'+v+'</button>').join('');
}
function compare(a,b,w,reveal){
  const left=answers[a][w],right=answers[b][w],choices=distinguish(a,b);
  const result=left!==right?'The two answers differ.':left?'Both graphs allow a crossing.':'Neither graph allows a crossing.';
  let detail=left!==right?'These two histories require different messages.':
    'Try another set of joins. The old connections stay put.';
  if(!choices.length) detail='Try every continuation. Can any one of them distinguish these two graphs?';
  if(reveal)detail=choices.length
    ? 'Of the 64 continuations, '+choices.length+' distinguish the two graphs. A shortest test adds '+(joins(choices[0]).join(' and ')||'no joins')+'.'
    : 'All 64 continuations give the same answer on the two graphs. One message suffices for both.';
  return {left,right,choices,result,detail};
}
