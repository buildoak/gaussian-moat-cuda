// At (1,4) the norm is 17 and the height is 13.
// All attempted landings in this puzzle have two positive coordinates.
export const initial=[1,4], goal=[5,26];
export const moves=[[0,6],[3,5],[2,5],[1,5],[4,4]];
export const add=([x,y],[u,v])=>[x+u,y+v];
export const height=([x,y])=>x+3*y;
export const norm=([x,y])=>x*x+y*y;
export const score=p=>2*height(p)+(height(p)+3)%10/2;
export const show=p=>'('+p.join(', ')+')';
export const won=path=>path.length===5&&path.at(-1).every((v,i)=>v===goal[i]);

export function factor(n) {
  for(let d=2;d*d<=n;d++)if(n%d===0)return d;
  return 0;
}

export function tryJump(path,j){
  const p=path.at(-1), delta=moves[j], q=add(p,delta);
  const n=norm(q), d=factor(n);
  const lab=show(q);
  if(d) {
    const remark=d===5?'Look at the height, '+height(q)+'. Another multiple of five.':
      d===2?'Odd and odd, or even and even.':'Try another jump.';
    return {path,failed:q,message:lab+' gives '+n+' = '+d+' × '+n/d+'. '+remark};
  }
  const gain=score(q)-score(p);
  const next=path.concat([q]);
  const rest=5-next.length;
  const need=height(goal)-height(q);
  const result=won(next)?'We got there. Every jump scored 35.':
    !rest?'Four jumps. We wanted '+show(goal)+'.':
    need>18*rest?'We still need '+need+' and can gain at most '+18*rest+'.':
    'Can we gain '+need+' in '+(rest===1?'one jump?':rest+' jumps?');
  return {path:next,message:lab+' gives '+n+', a prime. The score went up by '+gain+'. '+result};
}

export function plot(path,failed){
  const size=13, loc=([x,y])=>[33+x*size,393-y*size];
  const edge='#dce6e8',ink='#163243',red='#a53921',green='#08776b',blue='#2e5f9b';
  const line=(p,q,color,width,dash='')=>'<line x1="'+p[0]+'" y1="'+p[1]+'" x2="'+q[0]+'" y2="'+q[1]+'" stroke="'+color+'" stroke-width="'+width+'" stroke-dasharray="'+(dash||'none')+'"/>';
  const dot=([x,y],c,r)=>'<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'"/>';
  const label=([x,y],s,c,side='middle')=>'<text x="'+x+'" y="'+y+'" fill="'+c+'" text-anchor="'+side+'">'+s+'</text>';
  let out='';
  for(let i=0;i<=18;i++) {
    out+=line(loc([i,0]),loc([i,29]),edge,1);
    if(i%5===0)out+=label([loc([i,0])[0],412],i,ink);
  }
  for(let i=0;i<=29;i++){
    out+=line(loc([0,i]),loc([18,i]),edge,1);
    if(i%5===0)out+=label([24,loc([0,i])[1]+5],i,ink,'end');
  }
  out+=dot(loc(goal),'white',10)+dot(loc(goal),blue,9)+dot(loc(goal),'white',6);
  out+=label([loc(goal)[0]+15,loc(goal)[1]-5],'(5, 26)',blue,'start');
  const here=loc(path.at(-1));
  if(path.length<5){
    for(const m of moves){
      const q=loc(add(path.at(-1),m));
      out+=line(here,q,'#97a6b3',1.35,'2 4')+dot(q,ink,3);
    }
  }
  for(let j=1;j<path.length;j++)out+=line(loc(path[j-1]),loc(path[j]),green,3.5);
  if(failed){
    const [x,y]=loc(failed);
    out+=line(here,[x,y],red,2,'5 4');
    for(const d of [-5,5])out+=line([x-d,y-5],[x+d,y+5],red,3.5);
  }
  for(const p of path)out+=dot(loc(p),'white',6.5)+dot(loc(p),green,5);
  return out;
}
