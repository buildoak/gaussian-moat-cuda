const ink = '#152f37', teal = '#006d60', rust = '#ac3718', blue = '#245997';
const sky = '#d5e5fa', sea = '#d0eee6', grey = '#607780';
const rounded = n => Math.round(n*100)/100;
const font = 'Arial, Helvetica, sans-serif';

export function svg(w, h, title, desc, body) {
  return '<svg xmlns="http://www.w3.org/2000/svg" width="'+w+'" height="'+h+
    '" viewBox="0 0 '+w+' '+h+'" role="img" aria-label="'+title+' '+desc+
    '"><title>'+title+'</title><desc>'+desc+'</desc><g font-family="'+font+
    '" fill="'+ink+'">'+body+'</g></svg>';
}
function circle(x, y, r, fill, stroke='none', sw=0) {
  return '<circle cx="'+x+'" cy="'+y+'" r="'+rounded(r)+'" fill="'+fill+
    '" stroke="'+stroke+'" stroke-width="'+sw+'"/>';
}
function line(x1, y1, x2, y2, stroke, sw, attrs='') {
  return '<path d="M'+x1+' '+y1+'L'+x2+' '+y2+'" stroke="'+stroke+
    '" stroke-width="'+sw+'" '+attrs+'/>';
}
function tag(x, y, text, color=ink, anchor='start', size=18) {
  // A thin white halo lets a coordinate sit on a grid line or band edge.
  const t = '<text x="'+x+'" y="'+y+'" text-anchor="'+anchor+
    '" font-size="'+size+'" font-weight="bold" ';
  return t+'stroke="white" stroke-width="5" stroke-linejoin="round">'+text+'</text>'+
    t+'fill="'+color+'">'+text+'</text>';
}

// Keep the changed jump or landing in the centre. Each grid square is 1 × 1.
function camera(R) {
  return {cx:R===47 ? 17 : 18, cy:R===47 ? 41 : 42.18, u:49, w:440, h:340};
}

function plot(graph, id, wide) {
  const {R, edited, sites, edges, reached} = graph;
  const small = R === 47;
  const {cx,cy,u,w,h} = wide ? {cx:17,cy:36.25,u:12.5,w:464,h:330} : camera(R);
  const X = x => rounded(w/2+(x-cx)*u), Y = y => rounded(h/2-(y-cy)*u);
  const rim = '<rect x="0.5" y="0.5" width="'+(w-1)+'" height="'+(h-1)+'" rx="9"';
  const clip = wide
    ? '<path d="M'+X(0)+' '+Y(0)+'V'+Y(50)+'H'+X(50)+'Z"/>'
    : rim+'/>';
  let s = '<defs><clipPath id="'+id+'">'+clip+'</clipPath></defs>'+
    '<g clip-path="url(#'+id+')">';
  if (!wide) s += '<rect width="'+w+'" height="'+h+'" fill="#eef2f2"/>';
  s += circle(X(0),Y(0),R*u,sky,'#50759e',1.4)+
       circle(X(0),Y(0),(R-2)*u,'#fbfdfc','#50759e',1.5);
  if (wide) {
    s += circle(X(0),Y(0),37*u,sea,'#4c7e74',1.3)+circle(X(0),Y(0),35*u,'white','#4c7e74',1.3);
  } else {
    for (let x = Math.ceil(cx-w/(2*u)); X(x) < w; x++)
      s += line(X(x),0,X(x),h,'#294c55',1,'opacity=".12"');
    for (let y = Math.ceil(cy-h/(2*u)); Y(y) > 0; y++)
      s += line(0,Y(y),w,Y(y),'#294c55',1,'opacity=".12"');
  }

  // Only the ink is cropped. Reachability above always uses the whole octant.
  const visible = p => X(p.x)>-u*2.2 && X(p.x)<w+u*2.2 && Y(p.y)>-u*2.2 && Y(p.y)<h+u*2.2;
  for (const [a,b] of edges) {
    if (!visible(a) && !visible(b)) continue;
    const added = a.extra || b.extra;
    const key = (a.x===17 && b.x===17 && a.y===40 && b.y===42) ||
      (added && (a.y===b.y || a.x===b.x));
    const color = added ? rust : !reached.has(a) ? '#607985' : key ? teal : '#468071';
    const width = wide ? (key ? 3.5 : 2) : (key ? 6 : 3.5);
    s += line(X(a.x),Y(a.y),X(b.x),Y(b.y),color,width);
  }

  if (small && edited) {
    const x = X(17), y = Y(41), r = wide ? 4 : 9;
    if (!wide) s += line(x,Y(40),x,Y(42),rust,3,'stroke-dasharray="6 6"');
    s += circle(x,y,r*1.8,'white')+
      line(x-r,y-r,x+r,y+r,rust,wide?2:4)+line(x-r,y+r,x+r,y-r,rust,wide?2:4);
  }
  if (wide) s += '</g>'; // Keep the two axis primes visible in full.
  for (const p of sites) {
    if (!visible(p)) continue;
    const x = X(p.x), y = Y(p.y), r = wide ? 4.3 : 8.5;
    if (p.extra) {
      const d = wide ? 9 : 19;
      s += '<rect x="'+(x-d/2)+'" y="'+(y-d/2)+'" width="'+d+'" height="'+d+
        '" transform="rotate(45 '+x+' '+y+')" fill="'+rust+'" stroke="white" stroke-width="1.6"/>';
    } else if (p.start) {
      s += '<rect x="'+(x-4.6)+'" y="'+(y-4.6)+'" width="9.2" height="9.2" fill="'+teal+
        '" stroke="white" stroke-width="1.2"/>';
    } else {
      s += reached.has(p) ? circle(x,y,r,teal,'white',wide?1.1:1.8) :
        circle(x,y,r-0.5,'white',grey,wide?1.6:2.4);
    }
  }
  if (!wide) s += '</g>';
  if (wide) {
    const c = camera(R);
    s += '<rect x="'+X(c.cx-c.w/(2*c.u))+'" y="'+Y(c.cy+c.h/(2*c.u))+
      '" width="'+rounded(c.w*u/c.u)+'" height="'+rounded(c.h*u/c.u)+
      '" rx="3" fill="none" stroke="'+ink+'" stroke-width="1.8" stroke-dasharray="5 4"/>'+
      tag(15,254,'Start 35–37',teal)+tag(w-10,26,'Finish '+(R-2)+'–'+R,blue,'end');
  } else {
    s += rim+' fill="none" stroke="#c5d1d1"/>';
    if (small) {
      s += tag(X(17)+17,Y(42)+6,'(17, 42)') + tag(X(17)+17,Y(40)+6,'(17, 40)');
      if (!edited) s += tag(X(17)-16,Y(41)+6,'2',teal,'end');
    } else {
      const x = X(19), y = Y(42);
      if (!edited) {
        s += '<rect x="'+(x-11)+'" y="'+(y-11)+'" width="22" height="22" transform="rotate(45 '+
          x+' '+y+')" fill="white" stroke="'+rust+'" stroke-width="2" stroke-dasharray="4 3"/>'+
          line(x-6,y,x+6,y,rust,2.5)+line(x,y-6,x,y+6,rust,2.5);
      } else {
        s += tag(X(18),y-13,'2',rust,'middle')+tag(x-16,Y(43)+6,'2',rust,'end')+
          tag(X(20)+15,Y(41)+6,'(20, 41)');
      }
      s += tag(X(17)-15,y+6,'(17, 42)',ink,'end') + tag(x+17,Y(44)+6,'(19, 44)') +
        tag(x+22,y+6,'(19, 42)',rust);
    }
    s += '<rect x="'+(w-151)+'" y="14" width="18" height="15" rx="2" fill="'+sky+
      '" stroke="'+blue+'"/>'+tag(w-13,28,'Finish '+(R-2)+'–'+R,blue,'end',17);
  }
  return {w,h,s};
}

export function closeup(graph, id='zoom') {
  const {w,h,s} = plot(graph,id,false);
  const {R, edited} = graph;
  const description = R===47 ?
    (edited ? 'A cross marks the missing jump. The prime at (17, 42) is now isolated.' :
      'The only way to (17, 42) in the blue band is a jump up from (17, 40).') :
    (edited ? 'From (17, 42) the orange diamond at (19, 42) opens jumps to (19, 44) and (20, 41).' :
      'The last reachable prime, (17, 42), falls short of the blue band. The plus sign marks an empty site.');
  return svg(w,h,'Finish at radii '+(R-2)+' to '+R+'.',description,s);
}

export function overview(graph) {
  const {w,h,s} = plot(graph,'sector',true);
  return svg(w,h,'The whole ring in one octant.',
    'Nine green squares mark the starts. A dashed rectangle marks the close-up. '+
    graph.reached.size+' of '+graph.sites.length+' dots are reachable. '+
    graph.arrived.length+' of '+graph.finishes.length+' real finishes can be reached.',s);
}
