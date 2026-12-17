const ink='#152f37', muted='#506669', teal='#007669', blue='#245997', rust='#ba411d', pale='#c3d0d1';
const round=v=>Number(v.toFixed(2));
const label=(x,y,value,color=ink,size=18,align='start',weight=400,attr='')=>
  `<text x="${x}" y="${y}" fill="${color}" font-family="Arial, Helvetica, sans-serif" font-weight="${weight}" font-size="${size}" text-anchor="${align}" ${attr}>${value}</text>`;
const stroke=(d,color,width=1,fill='none',attr='')=>
  `<path d="${d}" fill="${fill}" stroke="${color}" stroke-width="${width}" ${attr}/>`;
const line=(a,b,...args)=>stroke('M'+a+'L'+b,...args);
const circle=([x,y],r,fill,color='none',width=1,attr='')=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${color}" stroke-width="${width}" ${attr}/>`;
const square=([x,y],r,fill,color='white',width=1)=>stroke(`M${x-r},${y-r}h${2*r}v${2*r}h-${2*r}Z`,color,width,fill);
const tip=lookup([17,42]), entry=lookup([19,44]);
const radius=p=>Math.sqrt(n2(p)).toFixed(2);
const wrap=(w,h,title,body)=>`<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="${title}" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}" stroke-linecap="round" stroke-linejoin="round"><title>${title}</title><rect width="100%" height="100%" fill="white"/>${body}</svg>`;
function view(m,seen,route,pos=null,detail=false){
  const {lo,hi,origin,which}=m;
  const base=which===2||which===-1?58:48, scale=origin?301/base:545/base;
  const X=origin?36:45,Y=24+base*scale;
  const xy=([a,b])=>[round(X+a*scale),round(Y-b*scale)];
  const diagonal=r=>xy([r/Math.SQRT2,r/Math.SQRT2]);
  const arc=(r,rev=false)=>{
    const val=round(scale*r);
    const top=xy([0,r]), side=diagonal(r);
    return `${rev?side:top} A${val} ${val} 0 0 ${rev?0:1} ${rev?top:side}`;
  };
  let s='';
  function band(a,b,c,fill){
    s+=stroke('M'+arc(a)+'L'+arc(b,true)+'Z',c,1.45,fill);
    s+=label(X-11,xy([0,(a+b)/2])[1]+6,a===lo?lo:hi,c,18,'end',700);
  }
  s+=line(xy([0,hi]),xy([0,origin?0:lo]),muted,1.3)+line(diagonal(hi),diagonal(origin?0:lo),muted,1.3);
  band(lo,lo+2,teal,'#d0eee6');
  band(hi-2,hi,blue,'#d5e5fa');
  // Octant primes only. The extra teal point in the detached view is outside the shell.
  const done=seen.size===m.all.length;
  const gap=which===2 && done;
  const routeSet=new Set(route), active=new Set(m.inner);
  const current=pos??route.at(-1);
  const options=new Set(pos?m.neighbors.get(pos):[]);
  const edges=[];
  for(const p of m.graph) for(const q of m.neighbors.get(p)) if(n2(q)>n2(p)){
    const both=seen.has(p)&&seen.has(q);
    edges.push(line(xy(p),xy(q),both?teal:'#b6c5c8',both?(origin?1.65:2.4):(origin?.85:1.45)));
  }
  s+=edges.join('');
  const routeColor=origin?teal:rust;
  if(route.length>1) s+=stroke('M'+route.map(xy).join('L'),routeColor,origin?3:4);
  if(gap){
    s+=line(xy(tip),xy(entry),ink,2,'none','stroke-dasharray="3 4"');
    if(!origin) s+=stroke('M'+xy(tip)+'m-5 -5l10 10m-10 0l10 -10',ink,2.6);
    else {
      const chain=examples[1].map(lookup);
      s+=stroke('M'+chain.map(xy).join('L'),rust,2.6);
      for(const p of chain)s+=square(xy(p),3.6,rust);
    }
  }
  const keys=origin&&gap?new Set(examples[1].map(lookup)):new Set();
  for(const p of m.graph){
    if(keys.has(p))continue;
    const r=origin?3.15:4.75, reach=seen.has(p), highlighted=routeSet.has(p);
    const color=highlighted?routeColor:reach?teal:'white';
    if(active.has(p)&&!origin) s+=square(xy(p),5.1,color,highlighted?'white':ink,1.3);
    else s+=circle(xy(p),r,color,reach?'white':'#71878c',reach?.8:1.2);
  }
  if(!origin&&done)for(const p of route)s+=circle(xy(p),1.9,'white');
  if(origin) s+=label(23,351,'Origin',muted,18);
  if(current){
    const [x,y]=xy(current);
    if(pos){
      s+=circle([x,y],scale*2,'none',rust,1.3,'stroke-dasharray="3 4"');
      for(const q of options)s+=circle(xy(q),origin?4.1:6.1,'white',rust,2.25);
      s+=circle([x,y],origin?5:6,rust,'white',1.5);
    } else {
      s+=circle([x,y],origin?5.5:7.25,'none',ink,1.9);
    }
  }
  if(which===-1)return s;
  if(origin){
    // A local square lattice, centred on the current point, with the true radius-two circle.
    const center=gap?tip:current??zero;
    const zoom=([x,y])=>[351+(x-center[0])*29,101-(y-center[1])*29];
    for(let k=-2;k<=2;k++){
      s+=line([351+29*k,34],[351+29*k,168],'#d7dfe0');
      s+=line([284,101+29*k],[418,101+29*k],'#d7dfe0');
    }
    s+=circle([351,101],58,'none',teal,1.7);
    for(const p of m.graph) if(Math.abs(p[0]-center[0])<=2 && Math.abs(p[1]-center[1])<=2){
      const c=seen.has(p)?teal:'white';
      if(gap&&p===entry)s+=square(zoom(p),6,rust);
      else s+=circle(zoom(p),5,p===center&&pos?rust:c,options.has(p)?rust:seen.has(p)?'white':muted,1.8);
    }
    if(gap) s+=line([356,96],[402,50],ink,1.8,'none','stroke-dasharray="4 4"');
    s+=label(351,192,point(center),ink,19,'middle',700);
    s+=label(351,218,gap?'2² + 2² > 4':'Jump limit 2',gap?rust:muted,18,'middle');
    s+=label(351,286,seen.size-1,teal,32,'middle',700);
    s+=label(351,310,seen.size===2?'prime reached':'primes reached',muted,17,'middle');
  }else{
    const anchor=158;
    s+=label(49,258,pos?'Impala at':done?(m.end?'Across at':'Stopped at'):'Flooding',muted,18);
    s+=label(49,287,point(current??[...seen].sort(byRadius)[0]),ink,24,'start',700);
    s+=label(49,315,'r ≈ '+radius(current??[...seen].sort(byRadius)[0]),muted,19);
    if(gap) {
      s+=stroke('M'+xy(tip)+'l-20 26H75',ink,1.5);
      s+=label(75,xy(tip)[1]+48,'Origin’s limit (17, 42)',ink,18,'start',700);
    }
    if(detail){
      s+=square([anchor,332],5,teal,ink,1.2)+label(anchor+13,338,'Start',ink,17);
      s+=circle([anchor+101,332],5,teal)+label(anchor+114,338,'Reached',ink,17)+circle([anchor+212,332],5,rust)+circle([anchor+212,332],1.9,'white')+label(anchor+225,338,'Route',ink,17);
    }
  }
  return s;
}
function summary(m){
  if(m.which===0)return ['Across.','The outer band starts at 45.','(17, 42) lands just inside it.'];
  if(m.which===1)return ['A moat.','The band now starts at 46.','(17, 42) falls short.'];
  return ['Across again.','The crossing starts at (19, 44).','The origin can’t get there.'];
}
