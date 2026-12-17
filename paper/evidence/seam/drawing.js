'use strict';
const ink='#18363e',teal='#006552',blue='#2059a2',rust='#ab3513',paper='#fff',soft='#556c71';
const box=(x,y,w,h,fill)=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}"/>`;
const text=(x,y,t,size=21,color=ink,weight=480,pos='start')=>`<text x="${x}" y="${y}" font-family="Arial,Helvetica,sans-serif" font-size="${size}" font-weight="${weight}" text-anchor="${pos}" fill="${color}">${t}</text>`;
const dot=(x,y,r,fill,stroke=paper,th=1.7)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${th}"/>`;
const line=(x,y,u,v,c=ink,w=2)=>`<path d="M${x} ${y} L${u} ${v}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round"/>`;
function wrap(w,h,title,content) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" role="img" aria-label="${title}"><title>${title}</title>${box(0,0,w,h,paper)}${content}</svg>`;
}
function picture(state){
  const {M,mode,old,seeds,live,paths,route}=state;
  const scale=47, px=x=>57+scale*x,py=y=>46+scale*(19-y);
  const here=k=>X(k)<=10&&Y(k)>=12;
  const points=sites.filter(here);
  const on=k=>live.includes(k);
  const ex=k=>px(X(k)),ey=k=>py(Y(k));
  const cut=`M${px(0)} ${py(16)} A${16*scale} ${16*scale} 0 0 1 ${px(Math.sqrt(16**2-11.5**2))} ${py(11.5)}`;
  const inside=`M${px(0)} ${py(14)} A${14*scale} ${14*scale} 0 0 1 ${px(Math.sqrt(14**2-11.5**2))} ${py(11.5)}`;
  const band=cut+` H${px(Math.sqrt(14**2-11.5**2))} A${14*scale} ${14*scale} 0 0 0 ${px(0)} ${py(14)} Z`;
  let s=`<path fill="#e5f2ee" d="${band}"/>`;
  s+=`<path fill="none" d="${inside}" stroke="#8ab6ae" stroke-width="1.7" stroke-dasharray="6 6"/><path fill="none" d="${cut}" stroke="#227662" stroke-width="2"/>`;
  for(let x=0;x<=10;x++){
    for(let y=12;y<=19;y++)s+=dot(px(x),py(y),1.7,'#abbfc2','none');
    s+=text(px(x),432,x,19,soft,500,'middle');
  }
  for(let y=12;y<=19;y++)s+=text(21,py(y)+6,y,19,soft,500,'middle');
  function step(p,q,c,w){return line(ex(p),ey(p),ex(q),ey(q),c,w);}
  for(const p of points)for(const q of points)if(p<q&&edge(p,q)&&on(p)&&on(q)){
    if(old.includes(p)&&old.includes(q)&&mode==='links')continue;
    s+=step(p,q,paths.has(p)?'#80a5a5':'#b4c3c7',3.5);
  }
  for(let i=1;i<route.length;i++)s+=step(route[i-1],route[i],paper,9);
  for(let i=1;i<route.length;i++)s+=step(route[i-1],route[i],mode==='seed'?rust:teal,5.5);
  const grey='#a5b5b9';
  for(const k of points){
    let paint=paths.has(k)?teal:ink;
    if(k===target)paint=blue;
    if(k===door)paint=rust;
    if(!on(k))paint=grey;
    if(old.includes(k)){
      const rim=seeds.includes(k)?(mode==='seed'&&k!==source?rust:teal):ink;
      s+=dot(ex(k),ey(k),16,paper,rim,3.5);
    }
    s+=dot(ex(k),ey(k),[target,door].includes(k)?11:8.5,on(k)?paint:paper,paint===grey?grey:paper,2);
    if(!on(k)&&handoff.kept.includes(k))s+=line(ex(k)-9,ey(k)-9,ex(k)+9,ey(k)+9,rust,2.8);
  }
  s+=text(ex(door)+18,ey(door)-19,'7, 18',20,on(door)?rust:soft,700,'middle');
  s+=text(ex(target)-32,ey(target)-17,'Q',25,blue,700);
  s+=text(ex(source)-32,ey(source)+25,'A',23,teal,700);
  s+=text(198,358,'Radii 14 to 16',20,teal,650)+line(276,330,294,278,teal,1.7);
  return wrap(604,447,'Cut at radius sixteen. A is the one marked contact. Q is just outside the cut. '+(paths.has(target)?'A route is shown.':'There is no route in this state.'),s);
}
function plate() {
  const t=resume(373,'full');
  let s=picture(t);
  s+=text(638,46,'The four contacts',25,ink,700);
  s+=line(638,66,978,66);
  [[1308,'A    (8, 13)','From zero'],[1504,'(4, 15)',''],[1502,'(2, 15)','Together'],[1401,'(1, 14)','']].forEach(([k,label,note],i)=>{
    const y=100+i*50;
    const c=i===0?teal:ink;
    s+=dot(656,y,14,paper,c,3.2)+dot(656,y,7,teal,paper);
    s+=text(689,y+7,label,22,ink,500)+text(855,y+7,note,22,c,650);
  });
  s+=line(811,150,824,150)+line(824,150,824,250)+line(811,250,824,250)+line(824,200,841,200);
  s+=line(638,282,978,282)+text(638,327,'Q = (1, 16)',23,blue,650);
  s+=text(638,368,'Distance to Q',21,ink)+text(973,368,'√257',22,blue,700,'end');
  s+=text(638,410,'Distance we need',21,ink)+text(973,410,'√373',22,rust,700,'end');
  return wrap(1000,447,'How far out to come back to Q',s);
}
