'use strict';
// Only the small prime and boundary scenes are numerical examples.
// Tile/port and streaming scenes are explicitly schematic finite graphs.
const $ = id => document.getElementById(id);
const BLUE='#2747df', RED='#bf432c', INK='#222321', GRAY='#b4b6ac', GOLD='#9b7100';
const circle=(x,y,r,fill=INK,extra='')=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${extra}/>`;
const line=(x,y,u,v,color=INK,width=1,extra='')=>`<line x1="${x}" y1="${y}" x2="${u}" y2="${v}" stroke="${color}" stroke-width="${width}" ${extra}/>`;
const text=(x,y,t,extra='')=>`<text x="${x}" y="${y}" ${extra}>${t}</text>`;
const rect=(x,y,w,h,fill='none',stroke=INK,extra='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" ${extra}/>`;
const poly=(points,color,width=2,extra='')=>`<polyline points="${points.map(p=>p.join(',')).join(' ')}" fill="none" stroke="${color}" stroke-width="${width}" stroke-linejoin="round" stroke-linecap="round" ${extra}/>`;
function isPrime(n){if(n<2||!Number.isInteger(n))return false;for(let d=2;d*d<=n;d++)if(n%d===0)return false;return true;}
function gaussianPrime(x,y){if(x===0||y===0){const p=Math.abs(x||y);return isPrime(p)&&p%4===3;}return isPrime(x*x+y*y);}
function ring(){
 let s='',cx=295,cy=275,scale=10,ri=10,ro=22;
 const wedge=`M${cx} ${cy-ri*scale} L${cx} ${cy-ro*scale} A${ro*scale} ${ro*scale} 0 0 1 ${cx+ro*scale/Math.sqrt(2)} ${cy-ro*scale/Math.sqrt(2)} L${cx+ri*scale/Math.sqrt(2)} ${cy-ri*scale/Math.sqrt(2)} A${ri*scale} ${ri*scale} 0 0 0 ${cx} ${cy-ri*scale} Z`;
 s+=`<defs><clipPath id="octantClip"><path d="${wedge}"/></clipPath></defs><path d="${wedge}" fill="#2747df0e"/>`;
 s+=line(38,cy,553,cy,'#bbbdb4',1)+line(cx,22,cx,526,'#bbbdb4',1);
 for(let x=-23;x<=23;x++)for(let y=-23;y<=23;y++){let n=x*x+y*y;if(n>=ri*ri&&n<=ro*ro&&gaussianPrime(x,y))s+=circle(cx+x*scale,cy-y*scale,1.75,x>=0&&y>=x?BLUE:'#777a71');}
 s+=circle(cx,cy,ri*scale,'none',`stroke="${INK}" stroke-width="1.4"`)+circle(cx,cy,ro*scale,'none',`stroke="${INK}" stroke-width="1.4"`);
 s+=`<g clip-path="url(#octantClip)" stroke="${BLUE}" stroke-width="1" opacity=".48">`;
 for(let i=0;i<9;i++){s+=line(cx+i*30,28,cx+i*30,cy,BLUE,1);s+=line(cx,cy-i*30,540,cy-i*30,BLUE,1);}s+='</g>';
 s+=line(cx,cy-ri*scale,cx,cy-ro*scale,BLUE,2)+line(cx+ri*scale/Math.sqrt(2),cy-ri*scale/Math.sqrt(2),cx+ro*scale/Math.sqrt(2),cy-ro*scale/Math.sqrt(2),BLUE,2);
 s+=circle(cx,cy,3)+text(cx+12,cy+23,'0')+text(88,110,'prime stepping stones', 'style="font-size:13px"')+poly([[180,120],[156,153],[161,169]],'#73766d',1);
 s+=text(412,47,'only this slice',`style="fill:${BLUE};font-family:Georgia;font-style:italic;font-size:20px"`)+poly([[436,60],[417,80],[395,93]],BLUE,1.5);
 s+=text(256,227,'inside', 'style="font-family:Georgia;font-style:italic;font-size:20px"')+text(433,503,'outside', 'style="font-family:Georgia;font-style:italic;font-size:20px"');
 s+=text(35,349,'Rᵢ')+line(63,343,200,308,INK,1)+text(44,437,'Rₒ')+line(73,430,136,425,INK,1);
 $('ring').innerHTML=s;
}
const primePoints=[];for(let x=-13;x<=13;x++)for(let y=-10;y<=10;y++)if(gaussianPrime(x,y))primePoints.push([x,y]);
let graphSummary={};
function primeGraph(){
 const k=Number($('jump').value),points=primePoints,edges=[],adj=points.map(()=>[]),seed=points.findIndex(([x,y])=>x===1&&y===1);
 for(let i=0;i<points.length;i++)for(let j=i+1;j<points.length;j++){const d=(points[i][0]-points[j][0])**2+(points[i][1]-points[j][1])**2;if(d<=k){edges.push([i,j]);adj[i].push(j);adj[j].push(i);}}
 const reached=new Set([seed]),queue=[seed];for(let at=0;at<queue.length;at++)for(const j of adj[queue[at]])if(!reached.has(j)){reached.add(j);queue.push(j);}
 const coord=([x,y])=>[280+x*18,212-y*18];let s='';
 for(let x=-13;x<=13;x++)for(let y=-10;y<=10;y++){const[a,b]=coord([x,y]);s+=circle(a,b,.8,'#cdcec5');}
 s+=line(28,212,532,212,'#a8aba1',1)+line(280,18,280,410,'#a8aba1',1);
 for(const[i,j]of edges){const[a,b]=coord(points[i]),[c,d]=coord(points[j]);s+=line(a,b,c,d,reached.has(i)?BLUE:'#babcb3',.8,`opacity="${k>16?.15:.35}"`);}
 for(let i=0;i<points.length;i++){const[a,b]=coord(points[i]);s+=circle(a,b,3.3,reached.has(i)?BLUE:'#898c81');}
 const[a,b]=coord(points[seed]);s+=circle(a,b,7,'#e8ee80',`stroke="${BLUE}" stroke-width="2"`)+text(a+12,b-13,'seed (1,1)',`style="fill:${BLUE}"`);
 s+=text(510,235,'a')+text(293,26,'b')+text(283,235,'0')+text(40,415,'−13 ≤ a ≤ 13; −10 ≤ b ≤ 10','style="font-size:12px"');
 $('primeGraph').innerHTML=s;$('jumpValue').value=k;
 graphSummary={k,points:points.length,edges:edges.length,reached:reached.size};
 $('primeStats').textContent=`${points.length} prime points · ${edges.length} legal edges · ${reached.size} reached from the seed. Jump length ≤ ${Math.sqrt(k).toFixed(3)}.`;
}
// Deliberate schematic: blue has two distinct left-face ports, joined through
// the interior. Red is a separate halo component; gray never reaches a port.
const paths=[{c:BLUE,p:[[120,120],[163,139],[222,160],[265,211],[224,252],[169,281],[120,300]]},{c:BLUE,p:[[265,211],[327,218],[390,201],[440,187]]},{c:RED,p:[[265,50],[287,103],[325,132],[381,150],[440,145]]},{c:'#777b6f',p:[[310,316],[348,339],[362,300]]}];
const tileCaptions=[
 'Several components live in this square. Blue and red are not connected. Treating the whole tile as one node would create a fake route.',
 'The halo gives the tile peripheral vision. Its width is chosen from the maximum legal jump, so a boundary edge has somewhere to live.',
 'Outlined groups are ports. L0 and L1 are separate inside the left strip, but both have halo label A: the blue path connects them through the interior.',
 'Keep port identities and their connectivity partition: {L0, L1, R0} share A; {T0, R1} share B. The isolated interior component has no interface to carry forward.'
];
let tileStage=0;
function tileDiagram(stage=tileStage){
 tileStage=stage;let s='';
 if(stage<3){
  if(stage>=1)s+=rect(80,35,400,400,'#eceee777','#8f9587','stroke-dasharray="6 5"');
  s+=rect(120,75,320,320,'#fdfcf880',INK,'stroke-width="2"');
  if(stage>=2){s+=rect(80,35,80,400,'#2747df0a','none')+rect(400,35,80,400,'#2747df0a','none')+rect(80,35,400,80,'#bf432c08','none')+rect(80,355,400,80,'#bf432c08','none');}
  for(const path of paths){const visible=stage===0?path.p.filter(([x,y])=>x>=120&&x<=440&&y>=75&&y<=365):path.p;s+=poly(visible,path.c,3);for(const[x,y]of visible)s+=circle(x,y,5,path.c);}
  s+=text(218,427,stage>=1?'proper tile + halo':'proper tile','style="font-family:Georgia;font-style:italic;font-size:18px"');
  if(stage===1){s+=text(24,31,'halo',`style="fill:${BLUE}"`)+line(63,35,80,56,BLUE,1)+text(227,20,'extra width C',`style="fill:${BLUE}"`);}
  if(stage>=2){for(const[x,y,label,c]of [[120,120,'L0',BLUE],[120,300,'L1',BLUE],[440,187,'R0',BLUE],[440,145,'R1',RED]])s+=circle(x,y,16,'none',`stroke="${c}" stroke-width="2"`)+text(x+(x>400?21:-44),y-17,label,`style="fill:${c};font-size:15px"`);s+=`<ellipse cx="276" cy="77" rx="29" ry="43" fill="none" stroke="${RED}" stroke-width="2"/>`+text(225,28,'T0',`style="fill:${RED}"`)+text(203,196,'A',`style="fill:${BLUE};font-size:22px"`)+text(338,87,'B',`style="fill:${RED};font-size:22px"`);}
 }else{
  s+=rect(30,50,500,148,'#2747df06',BLUE)+text(50,80,'HALO COMPONENT A',`style="fill:${BLUE};font-size:14px"`);
  s+=line(120,132,440,132,BLUE,3);for(const[x,label]of [[120,'L0'],[280,'L1'],[440,'R0']])s+=circle(x,132,22,'#fdfcf8',`stroke="${BLUE}" stroke-width="2"`)+text(x,138,label,'text-anchor="middle"');
  s+=rect(30,225,500,135,'#bf432c06',RED)+text(50,255,'HALO COMPONENT B',`style="fill:${RED};font-size:14px"`)+line(185,301,375,301,RED,3);
  for(const[x,label]of [[185,'T0'],[375,'R1']])s+=circle(x,301,22,'#fdfcf8',`stroke="${RED}" stroke-width="2"`)+text(x,307,label,'text-anchor="middle"');
  s+=text(280,405,'Separate labels. No invented bridge.','text-anchor="middle" style="font-family:Georgia;font-style:italic;font-size:20px"');
 }
 $('tileDiagram').innerHTML=s;$('tileCaption').textContent=tileCaptions[stage];
 document.querySelectorAll('[data-stage]').forEach(b=>b.setAttribute('aria-pressed',String(Number(b.dataset.stage)===stage)));
}
function stitchDiagram(){
 let s=rect(30,62,245,250,'#fdfcf8',INK,'stroke-width="1.7"')+rect(275,62,245,250,'#fdfcf8',INK,'stroke-width="1.7"');
 s+=rect(250,37,50,300,'#e8ee8044','#84876e','stroke-dasharray="5 5"');
 s+=text(110,32,'TILE A')+text(370,32,'TILE B');
 const p1=[[60,129],[135,166],[213,142],[275,160],[345,126],[418,145],[488,119]],p2=[[60,264],[153,238],[213,266],[275,244],[346,270],[418,232],[490,260]];
 s+=poly(p1,BLUE,3)+poly(p2,RED,3);for(const[x,y]of p1)s+=circle(x,y,5,BLUE);for(const[x,y]of p2)s+=circle(x,y,5,RED);
 s+=circle(275,160,19,'#fdfcf8',`stroke="${BLUE}" stroke-width="2"`)+text(275,165,'0','text-anchor="middle"');
 s+=circle(275,244,19,'#fdfcf8',`stroke="${RED}" stroke-width="2"`)+text(275,249,'1','text-anchor="middle"');
 s+=text(67,97,'local label 4',`style="fill:${BLUE};font-size:12px"`)+text(357,97,'local label 9',`style="fill:${BLUE};font-size:12px"`);
 s+=text(280,364,'same physical strip → same port order','text-anchor="middle" style="font-size:14px"');$('stitchDiagram').innerHTML=s;
}
function streamDiagram(){
 const n=Number($('scan').value),has=$('hasPath').checked;let s='';
 const ypos=[180,143,182,127,164,110,145];
 for(let i=0;i<7;i++){
  const x=29+i*72;let fill=i<n-1?'#eceee4':i===n-1?'#2747df10':'#fdfcf8';
  s+=rect(x,55,66,220,fill,i===n-1?BLUE:'#c7cabf',i===n-1?'stroke-width="2"':'');s+=text(x+33,305,String(i+1),'text-anchor="middle"');
  if(i<6){const active=i+1<n;let c=active?BLUE:'#bcc0b4';if(i!==2||has)s+=line(x+33,ypos[i],x+105,ypos[i+1],c,active?3:1.5,active?'':'stroke-dasharray="4 6"');}
  const visible=i<n;s+=circle(x+33,ypos[i],8,visible?BLUE:'#fdfcf8',`stroke="${visible?BLUE:'#a7ac9f'}" stroke-width="2"`);
 }
 s+=text(62,220,'I','text-anchor="middle"')+text(350,206,'O','text-anchor="middle"');
 if(!has)s+=text(243,193,'gap',`text-anchor="middle" style="fill:${RED};font-size:14px"`);
 if(n>0&&n<7)s+=text(29+(n-1)*72+33,35,'frontier',`text-anchor="middle" style="fill:${BLUE};font-size:12px"`);
 if(n===0)s+=text(280,30,'No columns ingested. No verdict.','text-anchor="middle" style="font-size:14px"');
 if(n===7)s+=text(280,30,'Complete finite scan','text-anchor="middle" style="font-size:14px"');
 $('streamDiagram').innerHTML=s;$('scanValue').value=n;
 const status=$('scanStatus');status.className='scan-status';
 if(has&&n>=5){status.textContent='SPAN found. Early exit is justified for existence; more tiles cannot undo this path.';status.classList.add('yes');}
 else if(n===7){status.textContent='NO SPAN in this complete toy graph. Full ingest finally permits a negative verdict.';status.classList.add('no');}
 else status.textContent='PENDING. “No path found yet” is not “no path exists.”';
}
function boundaryDiagram(){
 const ox=110,oy=440,u=18,p=[5,16],X=x=>ox+x*u,Y=y=>oy-y*u;let s='';
 s+=circle(ox,oy,11*u,'#bf432c0d',`stroke="${RED}" stroke-width="1.5"`);
 for(let x=-4;x<=20;x++)for(let y=1;y<=23;y++)s+=circle(X(x),Y(y),.8,'#d0d0c5');
 s+=circle(X(5),Y(16),6*u,'#2747df05',`stroke="${BLUE}" stroke-width="1.7"`);
 let count=0,min=Infinity;
 for(let dx=-6;dx<=6;dx++)for(let dy=-6;dy<=6;dy++)if(dx*dx+dy*dy<=36){const x=5+dx,y=16+dy;count++;min=Math.min(min,x*x+y*y);if($('latticeToggle').checked)s+=circle(X(x),Y(y),2.9,'#74786d');}
 const t=11/Math.sqrt(281),qx=5*t,qy=16*t;
 s+=line(X(5),Y(16),X(qx),Y(qy),BLUE,2,'stroke-dasharray="5 5"');
 s+=circle(X(5),Y(16),6,BLUE)+circle(X(2),Y(11),5,'#e8ee80',`stroke="${GOLD}" stroke-width="2"`)+circle(X(qx),Y(qy),4,'#fdfcf8',`stroke="${BLUE}" stroke-width="1.5"`);
 s+=text(333,78,'p = (5,16)',`style="fill:${BLUE};font-size:17px"`)+poly([[327,85],[295,105],[210,146]],BLUE,1);
 s+=text(340,145,'jump radius 6','style="font-size:14px"')+text(330,184,'113 lattice endpoints','style="font-size:13px"');
 s+=text(330,264,'closest: (2,11)',`style="fill:${GOLD};font-size:14px"`)+text(330,287,'radius² = 125 > 121','style="font-size:13px"')+poly([[322,267],[250,270],[154,244]],GOLD,1);
 s+=text(178,335,'inner disk: radius < 11',`style="fill:${RED};font-size:15px"`)+text(178,361,'no reachable lattice point',`style="fill:${RED};font-size:13px"`);
 s+=text(20,26,'Inset of the plane; origin below.','style="font-size:12px"');
 $('boundaryDiagram').innerHTML=s;
 return {offsets:count,minSquaredRadius:min,innerSquaredRadius:121,radialGap:Math.sqrt(281)-11};
}
ring();primeGraph();tileDiagram();stitchDiagram();streamDiagram();boundaryDiagram();
$('jump').addEventListener('input',primeGraph);
document.querySelectorAll('[data-stage]').forEach(b=>b.addEventListener('click',()=>tileDiagram(Number(b.dataset.stage))));
$('scan').addEventListener('input',streamDiagram);$('hasPath').addEventListener('change',streamDiagram);$('latticeToggle').addEventListener('change',boundaryDiagram);
// Optional page-native interface; the visual controls remain the primary path.
function readState(){return {primeGraph:graphSummary,tileStage,columns:Number($('scan').value),toyHasPath:$('hasPath').checked,scanStatus:$('scanStatus').textContent,reachableLatticeVisible:$('latticeToggle').checked};}
function configureDemo(input){
 if(!input||typeof input!=='object'||Array.isArray(input))throw new Error('Expected an object.');
 const ranges={k:[2,40],tileStage:[0,3],columns:[0,7]};
 for(const key of Object.keys(input)){if(key in ranges){if(!Number.isInteger(input[key])||input[key]<ranges[key][0]||input[key]>ranges[key][1])throw new Error(`Invalid ${key}.`);}else if(key==='toyHasPath'||key==='reachableLatticeVisible'){if(typeof input[key]!=='boolean')throw new Error(`Invalid ${key}.`);}else throw new Error('Unknown field.');}
 if(input.k!==undefined){$('jump').value=input.k;primeGraph();}if(input.tileStage!==undefined)tileDiagram(input.tileStage);
 if(input.columns!==undefined)$('scan').value=input.columns;if(input.toyHasPath!==undefined)$('hasPath').checked=input.toyHasPath;streamDiagram();
 if(input.reachableLatticeVisible!==undefined){$('latticeToggle').checked=input.reachableLatticeVisible;boundaryDiagram();}return readState();
}
if(document.modelContext?.registerTool){const lifecycle=new AbortController();const register=t=>{try{Promise.resolve(document.modelContext.registerTool(t,{signal:lifecycle.signal})).catch(()=>{});}catch{}};
 register({name:'read_moat_demo',description:'Read the current illustrative Gaussian moat demo controls and results. Not campaign data.',inputSchema:{type:'object',properties:{},additionalProperties:false},annotations:{readOnlyHint:true,untrustedContentHint:false},execute:readState});
 register({name:'configure_moat_demo',description:'Adjust the same finite toy examples shown by the visible controls. Does not run or certify a GPU experiment.',inputSchema:{type:'object',properties:{k:{type:'integer',minimum:2,maximum:40},tileStage:{type:'integer',minimum:0,maximum:3},columns:{type:'integer',minimum:0,maximum:7},toyHasPath:{type:'boolean'},reachableLatticeVisible:{type:'boolean'}},additionalProperties:false},annotations:{readOnlyHint:false,untrustedContentHint:false},execute:configureDemo});
 window.addEventListener('pagehide',()=>lifecycle.abort(),{once:true});
}
