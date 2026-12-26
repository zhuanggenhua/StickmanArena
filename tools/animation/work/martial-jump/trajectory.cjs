// The game and the reference board use the same timed AIR exposure list.
// Compiling the native motion never loads the browser's rendered characters.
const assert=require('node:assert/strict')
const {sequence,altitude,action}=require('./source.cjs')
const frames=require('./poses.cjs')
const track=sequence().map(({action,ticks,id,info})=>{
  const index=frames.findIndex(p=>p.id===id)
  assert(index>=0)
  return {index,action,ticks,info:info||(action===40?'原地起跳':'落地缓冲')}
})
assert.equal(track.filter(r=>r.action!==0).reduce((s,r)=>s+r.ticks,0),54)
assert.equal(new Set(track.map(r=>r.index)).size,frames.length)
const height=[]
let flightTick=0
for(const shot of track){
  for(let i=0;i<shot.ticks;i++){
    height.push((shot.action===41||shot.action===44)?+altitude(++flightTick).toFixed(2):0)
  }
}
const touch=height.findIndex((h,i)=>i>0&&height[i-1]>0&&!h)
assert.equal(flightTick,40)
assert.equal(touch,50)
const motion=require('./motion.cjs')(frames,track)
const land=action(17100).rows, offset=-11
module.exports={frames,track,height,touch,motion,land,offset}
