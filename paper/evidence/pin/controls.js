// Display only the original component that reaches both collars. Recompute
// the atlas, all the letters and the reading of those letters on every turn.
function pinboard(doc) {
  const get=s=>doc.getElementById(s), put=(id,value)=>{get(id).textContent=String(value);};
  const buttons=[...doc.querySelectorAll('[data-pin]')];
  const a=experiment(null);
  const pts=a.sites.map(([x,y])=>({x,y}));
  const small=components(pts).filter(c=>c.some(p=>norm(p.x,p.y)<=48**2) &&
                                        c.some(p=>norm(p.x,p.y)>=56**2));
  if (small.length!==1) throw Error('expected a single crossing group');
  const component=small[0], key=p=>address(p.x,p.y), name=p=>'('+p.join(', ')+')';
  function graph(result,hide=null) {
    const missing=hide && address(...hide), live=component.filter(p=>key(p)!==missing);
    const X=x=>32+18*(x-14), Y=y=>20+18*(53-y);
    const trail=new Set(result.path.map(p=>address(...p)));
    const path=result.path.map(([x,y])=>X(x)+','+Y(y)).join(' ');
    const ink='#385766', green='#007366', blue='#225996', red='#b64016';
    const accent=hide?blue:green;
    let str='<svg aria-hidden="true" xmlns="http://www.w3.org/2000/svg" width="280" height="288" viewBox="0 0 280 288" fill="none" stroke-linecap="round">';
    for(let x=14;x<=26;x++){
      str+='<path stroke="#e2eae9" d="M'+X(x)+' 13 V261"/>';
      if([14,16,19,20,23,26].includes(x))str+='<text x="'+(X(x)+(x===19?-3:x===20?3:0))+'" y="279" text-anchor="middle" font-size="13" fill="'+ink+'">'+x+'</text>';
    }
    for(let y=40;y<=53;y++){
      str+='<path stroke="#e2eae9" d="M25 '+Y(y)+' H255"/>';
      if(y%2===0 || y===53||y===47)str+='<text x="19" y="'+(Y(y)+4)+'" text-anchor="end" font-size="13" fill="'+ink+'">'+y+'</text>';
    }
    for(const [i,p] of live.entries())for(const q of live.slice(i+1))if(linked(p,q)){
      str+='<path stroke="#91a9ae" stroke-width="2" d="M'+X(p.x)+' '+Y(p.y)+' L'+X(q.x)+' '+Y(q.y)+'"/>';
    }
    if(path) str+='<polyline fill="none" stroke="'+accent+'" stroke-linejoin="round" stroke-width="4" points="'+path+'"/>';
    for(const p of live) {
      const x=X(p.x),y=Y(p.y),d=norm(p.x,p.y);
      const fill=trail.has(key(p))?accent:'#526976';
      if(d<=48**2)str+='<rect x="'+(x-8)+'" y="'+(y-8)+'" width="16" height="16" fill="white" stroke="#224b54" stroke-width="1.7" rx="1"/>';
      if(d>=56**2)str+='<circle cx="'+x+'" cy="'+y+'" r="8" fill="white" stroke="#224b54" stroke-width="2"/>';
      str+='<circle cx="'+x+'" cy="'+y+'" r="4.9" stroke="white" stroke-width="1" fill="'+fill+'"/>';
    }
    if(hide){
      const x=X(hide[0]),y=Y(hide[1]);
      str+='<circle cx="'+x+'" cy="'+y+'" r="8" fill="#fff4df"/><path d="M'+(x-5)+' '+(y-5)+' l10 10 m0 -10 l-10 10" stroke="'+red+'" stroke-width="3"/>';
    }
    return str+'</svg>';
  }
  const hex=n=>n.toString(16).padStart(2,'0');
  const pathLabel=result=>result.path.length?result.path.map(name).join(' → '):'No crossing.';
  get('original').innerHTML=graph(a);
  put('firstwalk',pathLabel(a));
  put('firstcount',a.path.length-1+' jumps');
  const words=[
    'We have two copies of the same board. Try covering the second landing. Can we still get across in five jumps?',
    'Another starting prime will do. We have to come up from (23, 42). Three farmers must change a bit in the part of the letter that tells us which groups meet the inner collar.',
    'Four farmers have lost a prime. All four can still get round it in their own surveys and strips. The collector receives exactly the same letters. How is he to know that we need an extra jump?',
    'The prime at (20, 47) was the only way from the two lower branches to the upper one. No other group can take us across.',
    'From (20, 47) we would like to jump straight to (19, 50). The impala would need more than two units. It can no longer get across.',
    'There is a prime on the outer collar at (20, 53). It has lost its only neighbour.',
    'Our group has lost its only prime on the outer collar. This time the collector can tell something has happened.'
  ];
  function show(i){
    const pin=i?a.path[i-1]:null, b=experiment(pin), diff=changes(a,b);
    buttons.forEach((button,n)=>button.setAttribute('aria-pressed',String(i===n)));
    const number=diff.flat().length, changed=diff.filter(cols=>cols.length).length;
    put('flag',pin?'Pin at '+name(pin):'Second copy');
    put('length',b.yes?(b.path.length-1)+' jumps':'No crossing');
    put('verdict',b.yes?'Yes':'No');
    put('count',number);
    put('touched',changed+' of '+a.letters.length);
    put('inventory',b.sites.length);
    get('second').innerHTML=graph(b,pin);
    put('secondwalk',pathLabel(b));
    put('why',words[i]);
    const affected=a.tiles.map((t,n)=>n).filter(n=>a.tiles[n].points.length!==b.tiles[n].points.length);
    put('caption',affected.length?'Letters from all '+affected.length+' surveys that see the pin':'No landings covered');
    get('details').hidden=!affected.length;
    get('edits').innerHTML=affected.map(n=>{
      const t=a.letters[n], r=b.letters[n];
      const row=diff[n].map(k=>'<span>'+k+' &nbsp; <samp>'+hex(t.letter[k])+' → '+hex(r.letter[k])+'</samp></span>').join('');
      return '<tr><th scope="row">'+name([t.i,t.j])+'</th><td>'+diff[n].length+'</td><td>'+(row||'Same letter')+'</td></tr>';
    }).join('');
    return {b,diff,affected};
  }
  buttons.forEach((b,i)=>b.addEventListener('click',()=>show(i)));
  show(2);
  return show;
}
