// Dots in a layer are in order of x, then y. We count the continuations
// before picking a jump. No list of four billion walks is needed.
export function book(data, goal) {
  const {xy, links, layer, choices, limit} = data;
  if (goal !== 0 && goal !== 1) throw RangeError('Choose A or B');
  const target = xy.length - 2 + goal;
  const ways = xy.map(() => 0);
  ways[target] = 1;
  for (let i=target-1; i>=0; --i) {
    for (const j of links[i]) ways[i] += ways[j];
  }
  const total = ways[0];

  function route(number) {
    if (!Number.isInteger(number) || number < 1 || number > total) throw RangeError('No such walk');
    let left = number - 1, i = 0;
    const walk = [i];
    while (i !== target) {
      let next;
      for (const j of links[i]) {
        if (left < ways[j]) { next = j; break; }
        left -= ways[j];
      }
      if (next === undefined || layer[next] !== walk.length) throw Error('Lost the trail');
      walk.push(next);
      i = next;
    }
    return walk;
  }

  function number(walk) {
    if (walk.length !== limit+1 || walk[0] !== 0 || walk.at(-1) !== target) throw Error('Wrong endpoints or length');
    let rank = 1;
    for (let k=1; k<walk.length; ++k) {
      const to = walk[k], next = links[walk[k-1]];
      if (!next.includes(to)) throw Error('No such jump');
      for (const j of next) {
        if (j === to) break;
        rank += ways[j];
      }
    }
    return rank;
  }

  // Change a single digit. The step is the number of completions from
  // the next compulsory dot. The earlier and later jumps stay put.
  function stretch(n, slot) {
    const walk = route(n);
    const [a,b,count] = choices[slot], step = ways[walk[b]];
    const option = Math.floor((n-1)/step) % count;
    const select = i => {
      if (!Number.isInteger(i) || i<0 || i>=count) throw RangeError('No such option');
      return n + (i-option)*step;
    };
    return {a,b,count,option,select,step,walk};
  }
  return {total,route,number,stretch};
}

export function readNumber(text) {
  const s = text.trim();
  if (!/^(?:[1-9]\d{0,9}|[1-9]\d{0,2}(?:,\d{3}){1,3})$/.test(s)) return null;
  const n = Number(s.replaceAll(',',''));
  return Number.isSafeInteger(n) ? n : null;
}

export function picture(data, part, detail) {
  const {xy, links, layer, split, limit} = data;
  const {walk,a,b} = part;
  const from = detail ? a : 0, to = detail ? b : limit;
  const ids = xy.map((_,i)=>i).filter(i=>from<=layer[i] && layer[i]<=to);
  const [W,H,pad] = detail ? [302,224,33] : [492,354,29];
  const axis = k => {
    const values = ids.map(i=>xy[i][k]);
    return [Math.min(...values),Math.max(...values)];
  };
  const [x0,x1] = axis(0), [y0,y1] = axis(1);
  const scale = Math.min((W-2*pad)/(x1-x0 || 1),(H-2*pad)/(y1-y0 || 1));
  const rnd = x => +x.toFixed(2);
  const pt = i => [rnd(W/2+(xy[i][0]-(x0+x1)/2)*scale),
                   rnd(H/2-(xy[i][1]-(y0+y1)/2)*scale)];
  const green='#007465', blue='#245ba1', orange='#c54412', ink='#142f42';
  const line = (i,j,c,w) => '<path d="M'+pt(i)+'L'+pt(j)+'" fill="none" stroke="'+c+'" stroke-width="'+w+'" stroke-linecap="round"/>';
  const circle = (i,r,c) => {
    const [x,y]=pt(i);
    return '<circle cx="'+x+'" cy="'+y+'" r="'+r+'" fill="'+c+'"/>';
  };
  const label = (i,s,u,v) => {
    const [x,y] = pt(i);
    return '<text x="'+rnd(x+u)+'" y="'+rnd(y+v)+'" text-anchor="middle" font-size="16" font-weight="650" fill="'+ink+'" stroke="white" stroke-width="4" paint-order="stroke">'+s+'</text>';
  };
  let body='';
  for (const i of ids) {
    if (layer[i]<to) for (const j of links[i]) body+=line(i,j,'#bfcdcf',detail?2:1.6);
  }
  for (const i of ids) body+=circle(i,detail?4.1:2.5,'#9aafb4');
  for (let k=from; k<to; ++k) {
    const hit = a<=k && k<b;
    body += line(walk[k],walk[k+1],hit?orange:k<split?green:blue,detail?3.3:hit?4.7:2.1);
  }
  for (let k=from; k<=to; ++k) {
    const hit = a<=k && k<=b;
    body+=circle(walk[k],detail?5.1:hit?3.4:2.5,hit?orange:k<split?green:blue);
  }
  if (detail) {
    for (const k of [a,b]) {
      const i = walk[k], [x,y] = pt(i);
      const dx = x<W/2?-15:15;
      body+=circle(i,6,ink)+label(i,k,dx,y<H/2?-12:20);
    }
  } else {
    body += circle(0,4.5,green)+label(0,'S',-10,19);
    body += circle(walk[split],5.6,ink)+label(walk[split],'M',18,6);
    body += circle(walk[to],4.5,blue)+label(walk[to],walk[to]===xy.length-2?'A':'B',-15,-3);
  }
  return body;
}
