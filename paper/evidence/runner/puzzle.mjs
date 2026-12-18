// Shared by the page and its numerical tests. Coordinates in the two
// drawings refer to the same road, with number 0 at the point of delivery.
export const ink='#193544',blue='#255995',green='#087062',red='#B24319';
export const fmt=n=>n.toLocaleString('en-US');
export const radius=p=>Math.sqrt(p[0]**2+p[1]**2).toLocaleString('en-US',
    {minimumFractionDigits:3,maximumFractionDigits:3});
export const pair=p=>'('+fmt(p[0])+', '+fmt(p[1])+')';

export function shortcut(road,i){
  const [a,b,c]=road.slice(i-1,i+2);
  const x=c[0]-a[0],y=c[1]-a[1],cost=x*x+y*y;
  const ok=cost>0&&cost<=36;
  return {a,b,c,x,y,cost,ok};
}

export function goals(road){
  const [x,y]=road[1424];
  return {F:[x+4,y],G:[x+9,y-3],H:road[1426]};
}

export function eligible(road,k){
  if(k===0)return [road[0]];
  const r=66294370+k,[x,y]=road[117];
  const options=[road[115],road[116],[x-1,y-3],[x,y-4],road[117]];
  return options.filter(([u,v])=>r*r<=u*u+v*v&&u*u+v*v<=(r+6)**2);
}

export function race(road,k,target){
  const starts=eligible(road,k);
  const best=k>0&&starts.includes(road[117])?[road[117]]:starts;
  // The lower-bound certificate in formal/enclosure/price gives these
  // three starting values and the values at the three possible finishes.
  const start=k===0?1425:best.length===4?1310:1309;
  const end=target==='F'?1:0;
  return {start,end,steps:start-end,destination:goals(road)[target],best,starts};
}

// Along the shorter walk each jump has to reduce the price by one.
// On the original road the first jump of the detour costs us a turn.
export const price=i=>i===116?1310:i>116?1426-i:1425-i;

export function testPrices(change){
  const numbers=Array.from({length:1427},(_,i)=>price(i)+
    Number(change==='all'||(change==='first'&&i===0)));
  numbers.splice(116,1);
  const bad=numbers.findIndex((v,i)=>i>0&&Math.abs(v-numbers[i-1])>1);
  return {numbers,bad,anchored:numbers.at(-1)===0};
}

export function receipt({numbers,bad,anchored}){
  const type=(x,y,s,c=ink,size=19,bold=500)=>
    '<text x="'+x+'" y="'+y+'" text-anchor="middle" font-weight="'+bold+'" font-size="'+size+'" fill="'+c+'">'+s+'</text>';
  function jump(y,title,left,right,a,b){
    const ok=Math.abs(a-b)<=1,colour=ok?green:red;
    const cell=(x,who,v,flag)=>'<rect x="'+(x-57)+'" y="'+(y+12)+'" width="114" height="62" rx="9" fill="'+
      (flag?'#FCE6D8':'#E8F2F2')+'"/>'+type(x,y+5,who)+type(x,y+53,fmt(v),flag?red:ink,30,650);
    return type(192,y-27,title,colour,21,650)+cell(68,left,a,!ok)+cell(316,right,b,right==='H'&&!anchored)+
      type(192,y+37,'−'+(a-b),colour,25,650)+
      '<path d="M142 '+(y+54)+'h100l-9 -7m9 7l-9 7" stroke="'+colour+'" stroke-width="2.7" fill="none"/>';
  }
  return jump(57,'First jump','Start','Next prime',numbers[0],numbers[1])+
    '<path d="M20 154H364" fill="none" stroke="#C0D3D8"/>'+
    jump(213,'Last jump','Before H','H',numbers.at(-2),numbers.at(-1))+
    type(192,318,bad>0?'Two points in one jump?':anchored?'H still costs zero.':'H has to cost zero.',
      bad>0||!anchored?red:green,21,620);
}

const node=([x,y],r,fill,stroke='none',w=1.6)=>
  '<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+w+'"/>';
const rect=([x,y],w,fill,line='none',size=1.5)=>
  '<rect x="'+(x-w/2)+'" y="'+(y-w/2)+'" width="'+w+'" height="'+w+'" fill="'+fill+'" stroke="'+line+'" stroke-width="'+size+'"/>';
function segment(p,q,col,w,dash=''){
  return '<path d="M'+p+'L'+q+'" stroke="'+col+'" stroke-width="'+w+
    '" stroke-linecap="round" fill="none" stroke-dasharray="'+(dash||'none')+'"/>';
}

export function closeup(move,prime,erased){
  const {a,b,c,ok}=move;
  const sign=ok?green:red;
  const low=[0,1].map(i=>Math.min(a[i]-6,c[i]));
  const high=[0,1].map(i=>Math.max(a[i]+6,c[i]));
  const d=Math.min(24,364/(high[0]-low[0]+1),302/(high[1]-low[1]+1));
  const xy=([x,y])=>[192+d*(x-(low[0]+high[0])/2),164-d*(y-(low[1]+high[1])/2)];
  const [A,B,C]=[a,b,c].map(xy);
  let s=node(A,6*d,'#E8F2F2',blue,1.6);
  for(let x=low[0]-8;x<=high[0]+8;x++)for(let y=low[1]-6;y<=high[1]+6;y++){
    const p=[x,y],t=xy(p);
    if(t[0]<6||t[1]<6||t[0]>378||t[1]>322)continue;
    const good=prime(p);
    s+=node(t,good?3.6:1.15,good?'#8698A4':'#B7CCCD');
  }
  if(!erased)s+=segment(A,B,blue,3.8)+segment(B,C,blue,3.8);
  s+=segment(A,C,sign,erased?4.6:3.4,erased&&ok?'':'7 7');
  s+=rect(A,15,blue,'white',2)+node(C,8.7,sign,'white',2);
  if(!erased)s+=node(B,8,'white',ink,3);
  else {
    const [u,v]=B;
    s+=node(B,7,'white')+segment([u-4,v-4],[u+4,v+4],ink,2)+
       segment([u-4,v+4],[u+4,v-4],ink,2);
  }
  return s;
}

export function westTip(matrix,removed){
  const pt=(x,y)=>[192+18.5*x,164-18.5*y];
  let s='';
  for(let x=-8;x<=8;x++)for(let y=-8;y<=8;y++){
    const k=matrix[x+8][y+8],t=pt(x,y);
    const hole=x===-6&&y===0&&removed;
    s+=rect(t,17.6,hole?'white':['#F1F5F5','#B8E4D7','#F6D6BB'][k]);
    if(x*x+y*y<=36&&!hole)s+=node(t,2.2,k===1?green:red);
  }
  const a=pt(0,0),b=pt(-6,0);
  s+=node(a,6*18.5,'none',ink,2)+segment(a,b,removed?red:ink,3.3);
  s+=rect(a,16,green,'white',2)+node(b,8,removed?'white':red,removed?red:'white',2);
  for (const [t,label,col] of [[a,'W',green],[b,'X',red]]) {
    s+=rect([t[0],t[1]-25],23,'white');
    s+='<text x="'+t[0]+'" y="'+(t[1]-18)+'" text-anchor="middle" font-weight="700" fill="'+col+'" font-size="20">'+label+'</text>';
  }
  return s;
}

export function finish(road,key){
  const z=goals(road),[a,b]=road.slice(1424,1426);
  const pt=([x,y])=>[46+32*(x-a[0]),101-32*(y-a[1])];
  const boundary=[];
  for(let x=-1;x<=10;x+=.125){
    const [u,v]=pt([a[0]+x,Math.sqrt(66297530**2-(a[0]+x)**2)]);
    boundary.push([u,Math.max(16,Math.min(v,291))]);
  }
  let s='<path d="M'+boundary.join('L')+' L366,16 L14,16 Z" fill="#DBF0E8"/>';
  for(let i=1;i<boundary.length;i++)if(boundary[i][1]>16&&boundary[i][1]<291)
    s+=segment(boundary[i-1],boundary[i],green,1.7);
  for(let x=-1;x<=10;x++)for(let y=-5;y<=2;y++)
    s+=node(pt([a[0]+x,a[1]+y]),1.7,'#9AB6B7');
  for(const [p,q] of [[a,z.F],[a,b],[b,z.H],[b,z.G]])s+=segment(pt(p),pt(q),'#9CB1BD',2.8);
  const route=key==='F'?[a,z.F]:[a,b,z[key]];
  for(let i=1;i<route.length;i++)s+=segment(pt(route[i-1]),pt(route[i]),blue,4.5);
  s+=rect(pt(a),17,blue,'white',2)+node(pt(b),7.8,key==='F'?'#9CB1BD':blue,'white',2);
  function label([x,y],v,dy,col=ink,dx=0){
    return '<text x="'+(x+dx)+'" y="'+(y+dy)+'" font-size="19" text-anchor="middle" font-weight="600" fill="'+col+'">'+v+'</text>';
  }
  s+=label(pt(a),'1,424',-16)+label(pt(b),'1,425',26);
  for(const [t,p] of Object.entries(z)){
    s+=node(pt(p),key===t?10:8,key===t?green:'white',green,2.7);
    s+=label(pt(p),t,t==='G'?7:-17,green,t==='G'?23:0);
  }
  return s+label([192,314],'The shaded side is far enough.',0,green);
}
