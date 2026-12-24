// Recompute the four letters with the reader's program. Print statements
// about its output that Lean can check without trusting JavaScript.
import {readFileSync} from 'node:fs';
import assert from 'node:assert/strict';

const src=readFileSync(new URL('model.js',import.meta.url),'utf8');
const {survey,linked,decode}=Function(src+';return {survey,linked,decode}')();
const damage=process.argv[2]==='--damage';
assert(process.argv.length===(damage ? 3 : 2));

function nat(x) {
  assert(Number.isInteger(x)&&x>=0&&x<256);
  return String(x);
}
const list=(xs,f)=>'['+Array.from(xs,f).join(',')+']';
const xy=p=>'('+nat(p.x)+','+nat(p.y)+')';
const group=g=>list(g,xy);
const partition=gs=>list(gs,group);
const annotation=p=>'('+xy(p)+','+nat(p.mark)+','+nat(p.label)+')';
const arc=([p,q])=>'('+xy(p)+','+xy(q)+')';

console.log(`import TileOp.Letters
namespace TileOp.Annulus.FourCut.Letters
open Radial Worked Local
set_option Elab.async false
set_option maxRecDepth 4096

def annotated (d : Drawing) (R : Nat) : List (Point × Nat × Nat) :=
  d.points.map fun p =>
    (p,(if Drawing.inner p then 1 else if Drawing.outer R p then 2 else 0),d.label p)
def masks (w : Packet.Wire) (d : Drawing) : List Nat :=
  (List.range d.groups.length).map fun i =>
    (Packet.bit w 196 i).toNat + 2 * (Packet.bit w 212 i).toNat
def arcs (d : Drawing) : List (Point × Point) :=
  d.points.flatMap fun p =>
    (d.points.filter fun q => decide (p ≠ q ∧ distSq p q ≤ 4)).map fun q => (p,q)`);

for(const R of [47,48]) for(const i of [2,3]) {
  const {groups,points,faces,letter}=survey(i,7,35,R);
  const jumps=points.flatMap(p=>points.filter(q=>linked(p,q)).map(q=>[p,q]));
  assert.equal(letter.length,256);
  const {lists,mark}=decode(letter);
  const marks=groups.map((_,j)=>mark(j+1));
  const d=i===2?'west':'east';
  const spec=(R===47?'narrow':'wide')+' '+(i===2?'left':'right')+R;
  function test(lhs,rhs,byPacket=false){
    console.log('example : '+lhs+' = '+rhs+' := by');
    if(byPacket) console.log('  rw ['+d+R+'.packet]');
    console.log('  decide +kernel');
  }
  console.log('\n-- Tile ('+i+',7), outer radius '+R);
  test('annotated '+d+' '+R,list(points,annotation));
  test('arcs '+d,list(jumps,arc));
  test(d+'.groups',partition(groups));
  test(list(['bottom','top','left','right'],f=>d+'.ports .'+f),list(faces,partition));
  test(list([0,1,2,3],f=>'readFace (wire '+spec+') '+f),list(lists,x=>list(x,nat)),true);
  test('masks (wire '+spec+') '+d,list(marks,nat),true);
  const bytes=[...letter];
  if(damage&&i===2&&R===47) bytes[212]^=1;
  test('bytes (wire '+spec+')',list(bytes,nat),true);
}
console.log('end TileOp.Annulus.FourCut.Letters');
