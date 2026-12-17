// The picture uses distances. Tests of the two closed inequalities use integers.
export const base=66294370, R=66869534;
export const norm=p=>p[0]*p[0]+p[1]*p[1];
export const fmt=n=>n.toLocaleString('en-US');
export const radius=n=>Math.sqrt(n).toLocaleString('en-US',{minimumFractionDigits:3,maximumFractionDigits:3});
export const inside=(p,r)=>r*r<=norm(p)&&norm(p)<=(r+6)*(r+6);
export const success=(p,r)=>inside(p,r)&&p[2]===0;
export const name=p=>p[2]!==0?'':p[0]===39436262?'P':'Q';
export function position(points){
  const last=[];
  return points.map(p=>{
    const x=60+80*(Math.sqrt(norm(p))-base-1);
    let row=0;
    while(x-last[row]<15)row++;
    last[row]=x;
    return [x,146-row*16];
  });
}

export function result(p,r){
  if(norm(p)<r*r)return ['outside','Too close. You’ve put the impala inside the hole.'];
  if(!inside(p,r))return ['outside','Too far. I’m paying for delivery up to '+fmt(r+6)+'.'];
  if(p[2])return ['short','You can start here. The whole island has '+fmt(p[2])+
    (p[2]===1?' prime.':' primes.')+' The farthest is at '+radius(p[3])+'. You need to get to 66,869,528.'];
  return ['across',name(p)==='P'?'You’re across. Go three to the right and one down to Q. Another 860,102 jumps and you’re there.':
    'You’re across. Skip the first jump and start at Q. You still have 860,102 jumps to make.'];
}

export function draw(points,spots,r,pick,reveal){
  const start=60+80*(r-1-base),end=start+480;
  const line=(x,y,u,v,c,width=1.4)=>'<line x1="'+x+'" y1="'+y+'" x2="'+u+'" y2="'+v+'" stroke="'+c+'" stroke-width="'+width+'"/>';
  const text=(x,y,t,c='#3f5c6c',w=520)=>'<text x="'+x+'" y="'+y+'" fill="'+c+'" font-size="21" text-anchor="middle" font-weight="'+w+'">'+t+'</text>';
  let s='<rect x="'+start+'" y="38" width="480" height="122" fill="#e0f2ec"/>';
  const teal='#08776b',blue='#285c9d',brown='#aa441d',dark='#17384a';
  for(const x of [start,end])s+=line(x,38,x,164,teal,2.5);
  s+=text(start+240,26,'I’ll deliver to any prime in this band',teal,690);
  s+=line(32,160,728,160,'#6e8793',1.8);
  for(let j=1;j<=9;j++){
    const x=60+80*(j-1);
    s+=line(x,160,x,168,blue)+text(x,190,'+'+j);
  }
  s+=text(380,223,'Distance from zero, less 66,294,370');
  for(const [i,p] of points.entries()){
    if(!name(p))continue;
    const [x,y]=spots[i];
    s+='<path d="M '+x+' 64 V '+(y-11)+'" fill="none" stroke="#395262" stroke-dasharray="3 3" stroke-width="1.8"/>';
  }
  for(const [i,p] of points.entries()){
    const [x,y]=spots[i],label=name(p),win=reveal&&success(p,r);
    const c=!inside(p,r)?'#b3c1ca':win?teal:blue;
    if(i===pick)s+='<circle cx="'+x+'" cy="'+y+'" r="10.5" fill="none" stroke="'+brown+'" stroke-width="3.1"/>';
    s+='<circle data-pick="'+i+'" cx="'+x+'" cy="'+y+'" r="6.4" fill="'+c+'" stroke="white" stroke-width="1"/>';
    if(label){
      s+='<circle data-pick="'+i+'" cx="'+x+'" cy="'+y+'" r="2.3" fill="white"/>';
      s+=text(x,55,label,i===pick?brown:dark,760);
    }
  }
  return s;
}
