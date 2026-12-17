import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import {fileURLToPath} from 'node:url';
const dir=path.dirname(fileURLToPath(import.meta.url));
const dataPath=path.join(dir,'fixtures','scans.json');
const data=JSON.parse(fs.readFileSync(dataPath));
const byId=Object.fromEntries(data.records.map(r=>[r.id,r]));
const ink='#172F40', green='#08776B', blue='#285C9D', red='#BC5029', grey='#627684';
const paleGreen='#D9F0EA', paleBlue='#E1ECFB', paleGrey='#EDF2F5', rule='#CAD6DD';
const esc=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const text=(x,y,s,size=20,color=ink,anchor='start',weight=400)=>
  `<text x="${x}" y="${y}" font-size="${size}" font-weight="${weight}" fill="${color}" text-anchor="${anchor}">${esc(s)}</text>\n`;
const mid=(x,y,s,size=20,color=ink,weight=400)=>text(x,y,s,size,color,'middle',weight);
const title=(x,y,s,color=ink)=>text(x,y,s,23,color,'start',700);
const line=(x,y,u,v,color=ink,w=2,dash='')=>
  `<path d="M${x} ${y} L${u} ${v}" stroke="${color}" stroke-width="${w}" stroke-dasharray="${dash||'none'}" fill="none"/>\n`;
const rect=(x,y,w,h,fill,stroke='none',sw=2,dash='')=>
  `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" stroke-dasharray="${dash||'none'}"/>\n`;
const dot=(x,y,r,fill,stroke='none',sw=2.5)=>
  `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}"/>\n`;

function write(name,h,label,desc,body){
  const svg=`<svg xmlns="http://www.w3.org/2000/svg" width="940" height="${h}" viewBox="0 0 940 ${h}" role="img" aria-labelledby="title desc">
<title id="title">${esc(label)}</title><desc id="desc">${esc(desc)}</desc>
<rect width="940" height="${h}" fill="white"/>
<g font-family="Arial, Helvetica, Liberation Sans, sans-serif" stroke-linejoin="round" stroke-linecap="round">
${body}</g></svg>\n`;
  fs.writeFileSync(path.join(dir,name+'.svg'),svg);
}
const n=(v,d=0)=>v.toLocaleString('en-US',{minimumFractionDigits:d,maximumFractionDigits:d});
const cohort=name=>data.cohorts[name].map(id=>byId[id]);
const complete=r=>r.full_scan&&r.tiles.active===r.tiles.produced&&r.tiles.active===r.tiles.ingested;
for(const record of data.records){
  assert.equal(record.id,'P-'+record.profile_sha256.slice(0,12));
  const {r_inner,r_outer,width}=record.geometry;
  assert.equal(r_outer-r_inner,width);
}

// Two verdict lanes, with no interpolation across the untested gaps.
{
  const rows=cohort('neighborhood'),offset=72739000;
  assert.deepEqual(rows.map(r=>r.geometry.r_inner),[72739496,72739560,72739688,72740584,72740648,72740712]);
  assert.deepEqual(rows.map(r=>r.verdict),['SPANNING','MOAT','MOAT','MOAT','MOAT','SPANNING']);
  assert(rows.every(r=>complete(r)&&r.geometry.k_sq===36&&r.geometry.width===32768));
  const x=v=>142+(v-400)*0.54;
  let b=title(12,27,'Six full scans at K36')+text(922,27,'May campaign    ·    Width 32,768',20,ink,'end');
  for(const [y,label] of [[91,'SPANNING'],[196,'MOAT']]){
    b+=line(x(400),y,x(1800),y,rule,1.5)+text(124,y+7,label,19,ink,'end',700);
  }
  const offsets=rows.map(r=>r.geometry.r_inner-offset);
  for(const [i,r] of rows.entries()){
    const xx=x(offsets[i]),neg=r.verdict==='MOAT',y=neg?196:91;
    if(neg)b+=rect(xx-7,y-7,14,14,red);
    else b+=dot(xx,y,8,'white',blue,3);
    const stagger=i===4;
    if(stagger)b+=line(xx+3,y+12,xx+19,237,grey,1.4);
    b+=mid(xx+(stagger?23:i===3?-10:0),neg?(stagger?257:233):68,n(offsets[i]),19,ink,700);
  }
  for(const i of [0,4]){
    const l=x(offsets[i]),r=x(offsets[i+1]);
    assert.equal(offsets[i+1]-offsets[i],64);
    b+=line(l,150,r,150,ink,1.6)+line(l,144,l,156,ink,1.6)+line(r,144,r,156,ink,1.6)+mid((l+r)/2,139,'64',19);
  }
  b+=line(x(400),275,x(1800),275);
  for(let v=400;v<=1800;v+=200)b+=line(x(v),275,x(v),282)+mid(x(v),305,n(v),18);
  b+=mid(520,340,'Inner radius − 72,739,000',21);
  write('module6-k36-neighborhood',353,'Six selected May observations at fixed annular width',
    'At offsets 496 and 1,712 the detector reports SPANNING. At offsets 560, 688, 1,584 and 1,648 it reports MOAT. The two outer pairs are each 64 units apart.',b);
}

// Distinct measurements of elapsed time. The right-hand bars all start at zero.
{
  const rows=cohort('width'),audit=cohort('lower')[0];
  assert(rows.every(r=>complete(r)&&r.verdict==='MOAT'&&r.geometry.k_sq===36&&r.geometry.r_inner===80000000));
  assert.deepEqual(rows.map(r=>r.geometry.width),[15790,17000,18000,19000,20000,32768]);
  assert(complete(audit)&&audit.verdict==='MOAT');
  assert.deepEqual(audit.geometry,cohort('neighborhood')[1].geometry);
  const x=v=>71+(v-14)/20*382,y=v=>357-(v-150)/300*262;
  let b=title(12,27,'A   Full scans at fixed radius')+text(12,58,'K36   ·   Inner radius 80,000,000',20);
  b+=line(474,10,474,446,rule,1.5);
  b+=title(500,27,'B   One lower-K36 audit')+text(500,58,'September   ·   RTX 4090',20);
  for(let v=150;v<=450;v+=50)b+=line(x(14),y(v),x(34),y(v),rule,1.3)+text(59,y(v)+6,n(v),18,ink,'end');
  b+=line(x(14),y(450),x(14),y(150))+line(x(14),y(150),x(34),y(150));
  for(let v=15;v<=30;v+=5)b+=line(x(v),357,x(v),364)+mid(x(v),389,v,18);
  b+=mid(257,422,'Complete workload (million tiles)',20);
  b+=rect(78,103,166,58,'white')+text(85,122,'Engine total (s)',19,ink,'start',700)+text(85,149,'Labels give width',18);
  const positions=[[142,349],[180,321],[219,293],[258,265],[297,237],[341,115]];
  rows.forEach((r,i)=>{
    const xx=x(r.tiles.active/1e6),yy=y(r.timing.total),[a,h]=positions[i];
    b+=line(xx,yy,i===5?a+60:a-5,h-6,grey,1.5)+rect(a-3,h-17,60,21,'white')+dot(xx,yy,5.5,blue,'white',1.2)+text(a,h,n(r.geometry.width),18);
  });
  const bx=v=>502+v;
  for(const [i,label,value,color] of [[0,'Engine total',audit.timing.total,ink],[1,'CUDA dispatch',audit.timing.cuda_k1_k5,blue],[2,'CPU composition',audit.timing.compositor,green]]){
    const yy=110+i*87;
    b+=text(502,yy,label,20)+text(904,yy,n(value,3)+' s',20,ink,'end',700)+rect(502,yy+13,bx(value)-502,23,color);
  }
  b+=line(502,357,902,357);
  for(let v=0;v<=400;v+=100)b+=line(bx(v),357,bx(v),364)+mid(bx(v),389,v,18);
  b+=mid(702,422,'Separate timers (s)',20);
  write('module6-full-scan-cost',449,'K36 full scans and the timer scopes of a separate audit',
    'The six May observations range from 194.408 to 398.857 seconds. In the September audit the engine total, dispatch and composition timers measure 351.761, 263.307 and 69.205 seconds. The timers overlap in scope.',b);
}

// Each horizontal pair compares one annulus on the same H100 host.
{
  const x=v=>110+Math.log10(v)/Math.log10(400)*640;
  let b=title(12,27,'Time to a positive decision')+text(926,27,'H100 NVL    ·    Source 59c23d6',20,ink,'end');
  b+=text(12,76,'Case',19)+text(927,76,'Full / early',19,ink,'end',700);
  b+=dot(269,69,7,red)+text(285,76,'Early exit',20)+dot(458,69,7,'white',blue,3)+text(475,76,'Full scan',20);
  for(const v of [1,3,10,30,100,300])b+=line(x(v),95,x(v),362,rule,1.3)+mid(x(v),389,v,19);
  assert.deepEqual(data.pairs.map(p=>p.geometry.k_sq),[26,32,34,36,40]);
  data.pairs.forEach((p,i)=>{
    const early=byId[p.early],full=byId[p.full];
    assert(complete(full)&&!early.full_scan);
    for(const r of [early,full]){
      assert.deepEqual(r.geometry,p.geometry);
      assert.equal(r.verdict,'SPANNING');
      assert.equal(r.tiles.active,p.active);
    }
    assert.equal(early.timing.total,p.early_s);assert.equal(full.timing.total,p.full_s);
    const ratio=p.full_s/p.early_s;
    assert(Math.abs(p.ratio-ratio)<1e-10);
    const y=121+i*54,l=x(p.early_s),r=x(p.full_s);
    b+=text(12,y+7,'K'+p.geometry.k_sq,20,ink,'start',700)+line(l,y,r,y,grey,2.5);
    b+=dot(l,y,7,red)+dot(r,y,7,'white',blue,3);
    b+=rect(l-86,y-15,73,28,'white')+rect(r+13,y-15,75,28,'white')+text(l-16,y+7,n(p.early_s,3),19,ink,'end')+text(r+16,y+7,n(p.full_s,3),19);
    b+=text(927,y+7,n(ratio,ratio>100?1:2)+'×',21,ink,'end',700);
  });
  b+=mid(430,426,'Engine total in seconds (logarithmic scale)',20);
  write('module6-early-exit',439,'Full scan and early exit on five matched annuli',
    'Each row shows a single pair of measurements. The full-to-early time ratios are 1.55, 2.90, 5.82, 8.47 and 108.3 for K26, K32, K34, K36 and K40 respectively.',b);
}
console.log('PASS: Six positions and six complete negative scans checked, audit geometry matched, five timing pairs verified.');
