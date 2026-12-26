// Full-size WebP coordinates are authoritative. The measuring windows are
// the only transform used to place each hand annotation on the source.
const assert=require('node:assert/strict')
const windows=[[810,410],[815,410],[815,410],[820,410],[820,415],[825,415],[825,415],[830,415],[830,405],[835,395],[835,385],[840,375],[845,355],[850,335],[855,320],[855,305],[860,290],[860,275],[865,265],[865,250],[865,235],[870,225],[870,215],[875,205],[875,195],[875,190],[880,185],[880,180],[880,180],[885,175],[885,170],[890,170],[890,165],[895,170],[895,170],[900,175],[900,180],[900,180],[905,185],[905,190],[905,195],[910,205],[915,210],[915,220],[920,225],[920,235],[920,245],[925,250],[925,260],[930,270],[930,285],[935,295],[935,305],[940,320],[940,330],[945,345],[945,360],[945,375],[950,390],[950,405],[950,420],[945,430],[940,435],[935,440],[925,445],[910,450],[895,455],[895,455],[890,455],[895,450],[900,450],[905,445],[915,445],[920,440],[920,440],[920,435],[920,430],[920,425],[920,425],[915,420],[915,420],[915,415],[920,415],[920,410]]
const rows=[...require('./start.cjs'),...require('./rise.cjs'),...require('./end.cjs')]
const trace=[]
let local,key
assert.equal(rows.length,84)
for(const [i,[id,...coords]] of rows.entries()){
  assert.equal(id,i+20)
  const [x,y]=windows[i]
  if(coords.length===2) local=local.map((v,j)=>v+coords[j%2])
  else{
    assert.equal(coords.length,36,'Wrong number of landmarks at '+id)
    key=id
    local=coords
  }
  const p=Array.from({length:18},(_,j)=>[x+local[2*j]/1.5,y+local[2*j+1]/1.5])
  const front=[p[2],...p.slice(9,12)],rear=[p[2],...p.slice(12,15)]
  trace.push({id,key,trunk:p.slice(0,3),near:p.slice(3,6),far:p.slice(6,9),
    front,rear,spear:p.slice(15,17),shield:p[17],nearEstimated:id>=41&&id<=54,
    legsEstimated:id<31||id>=82,window:[x,y,320,240]})
}
module.exports=trace
