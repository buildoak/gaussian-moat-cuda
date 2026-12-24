// Compare the residue rule with division in build.mjs. The picture itself
// is drawn using only the column number and the very small table below.
export const table = new Map([[5,2],[3,null],[13,5],[409,143]]);
export const xs = Array.from({length:13},(_,i)=>39+i);
export const ys = Array.from({length:13},(_,i)=>1124-i);
export function rows(a,p) {
  const r=table.get(p);
  if(r===null)return a%p===0?[0]:[];
  const u=(a*r)%p,v=(p-u)%p;
  return u===v?[u]:[u,v];
}
export function series(a,p) {
  const offsets=rows(a,p);
  return ys.filter(b=>offsets.includes(b%p)).reverse();
}
export function grid(p,selected){
  const ink='#163243',red='#b24324',teal='#08776b';
  let s='<rect width="468" height="446" fill="#fff"/>';
  const text=(x,y,t,c=ink,size=17,bold=false)=>'<text font-size="'+size+'" font-weight="'+(bold?700:400)+'" x="'+x+'" y="'+y+'" fill="'+c+'" text-anchor="middle">'+t+'</text>';
  const X=a=>72+(a-39)*30.5,Y=b=>26+(1124-b)*30;
  s+='<rect x="'+(X(selected)-14)+'" y="3" width="28" height="425" rx="10" fill="#def2ec"/>';
  for(const b of ys){
    s+=text(26,Y(b)+6,b,ink,16);
    s+='<path stroke="#d2e2e5" d="M54 '+Y(b)+'h402"/>';
  }
  for(const a of xs){
    s+=text(X(a),422,a,selected===a?teal:ink,17,selected===a);
    const hit=series(a,p);
    for(const b of ys){
      const x=X(a),y=Y(b);
      const at=a===45&&b===1118;
      if(at)s+='<circle cx="'+x+'" cy="'+y+'" r="12" fill="white" stroke="'+ink+'" stroke-width="2"/>';
      if(hit.includes(b)){
        s+='<path stroke-width="3.2" stroke="'+red+'" d="M'+(x-5.5)+' '+(y-5.5)+'l11 11m0 -11l-11 11"/>';
      }else{
        s+='<circle cx="'+x+'" cy="'+y+'" r="'+(selected===a?4.8:3.2)+'" fill="'+(selected===a?teal:'#748e9b')+'"/>';
      }
    }
  }
  return s;
}
export function print(){
  const text=(x,y,t,sz=23,c='#172f40',w=400)=>'<text x="'+x+'" y="'+y+'" font-size="'+sz+'" font-weight="'+w+'" fill="'+c+'" text-anchor="middle">'+t+'</text>';
  let s='<rect width="1450" height="596" fill="white"/>';
  const panels=[[5,42,'Column 42','Remainder 1 or 4 on division by 5'],
                [3,42,'Every third row','In every third column'],
                [409,45,'The jump to (45, 1118)','409 divides the norm']];
  for(const [i,[p,a,hint,note]] of panels.entries()){
    const x=9+i*482;
    s+=text(x+234,39,'Try dividing by '+p,28,'#172f40',700);
    s+='<g transform="translate('+x+' 53)">'+grid(p,a)+'</g>';
    s+=text(x+234,525,hint,25,'#08776b',700);
    s+=text(x+234,565,note);
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" width="1450" height="596" viewBox="0 0 1450 596" role="img" aria-labelledby="title desc">\n<title id="title">One small part of a sieve</title>\n<desc id="desc">Crosses mark the points with norm divisible by the indicated prime. The ring in column 45 shows the landing rejected by 409.</desc>\n<g font-family="Arial,Helvetica,Liberation Sans,sans-serif" stroke-linecap="round">\n'+s.replaceAll('><','>\n<')+'\n</g>\n</svg>\n';
}
