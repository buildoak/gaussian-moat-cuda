const assert = require('node:assert/strict'), vm = require('node:vm'), fs = require('node:fs')
const html = fs.readFileSync(__dirname+'/index.html','utf8')
const checks = fs.readFileSync(__dirname+'/radii.tsv','utf8').trim().split('\n').slice(1).map(x=>x.split('\t'))
const ids = Array.from(html.matchAll(/ id="([^"]+)"/g),m=>m[1])
assert.equal(new Set(ids).size,ids.length)
const elements = new Map(ids.map(id=>[id,{value:'0',checked:id==='same',style:{setProperty(k,v){this[k]=v}},setAttribute(k,v){this[k]=v},addEventListener(k,v){this[k]=v}}]))
const get = name=>{assert(elements.has(name),name);return elements.get(name)}
const context=vm.createContext({document:{getElementById:get}})
const source=html.split('<script>')[1].split('</script>')[0]
vm.runInContext(source,context)
assert.equal(checks.length,6)
for(let i=0;i<6;i++){
  const [k,inner,r,x,y,m,l,d,edge,dist,gap,positive,count,wide]=checks[i]
  let useMore=!!(i%2)
  get('row').value=String(i>>1)
  get('row').change()
  get('same').checked=!useMore
  get('more').checked=useMore
  get(useMore?'more':'same').change()
  const text=name=>get(name).textContent
  const num=name=>text(name).replaceAll(',','').replaceAll('−','-')
  assert.equal(num('measured'),m)
  assert.equal(num('required'),l)
  assert.equal(BigInt(num('diff')),BigInt(d))
  assert.equal(text('threshold'), edge)
  assert.equal(text('distance'),dist)
  assert(text('explain').includes(gap))
  assert(text('verdict').includes(useMore?'given the scan':'reaches'))
  assert(num('sweep').includes(wide))
  assert(num('path').includes(inner))
  assert(num(useMore?'after':'at').startsWith(r))
  const pos=parseFloat(get('ruler').style['--at'])
  assert(17<pos && pos<83)
  assert.equal(pos>50,useMore)
  assert([320,360,389,428,480,615,736,1080].every(w=>Math.abs(50-pos)*(Math.min(w,800)*.89-50)/100>=12))
  for(const name of ['settings','drawing','answer','details'])assert.equal(get(name).hidden,false)
}
assert(vm.runInContext('Array.from({length:10001},(_,i)=>BigInt(i)).every(i=>{let x=floorRoot(i);return (x*x<=i && (x+1n)**2n>i)})',context))
console.log('Three recorded extrema. Six changes of state agree with independent exact and decimal comparisons. Control and marker geometry tested at eight widths. No browser launched.')
