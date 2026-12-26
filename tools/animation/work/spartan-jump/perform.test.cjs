const test=require('node:test')
const assert=require('node:assert/strict')
const {study,frames,motion,bake,order,supportFit,validate}=require('./perform.cjs')
const {sheet}=require('./board/build.cjs')
const {rot,pt,span}=require('../rig-preview/spartan-28.cjs')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const slot=id=>rig.parts.findIndex(part=>part.node===id)
const dist=([a,b],[x,y])=>Math.hypot(a-x,b-y)
const rotError=(a,b)=>Math.abs((a-b+540)%360-180)

test('calibration ticks are outside the 84 exposures and only motion channels are supplied',()=>{
  assert.deepEqual(Object.keys(motion).sort(),['frames','loop','orders','seconds'])
  assert.equal(frames.length,sheet.length+2)
  assert(frames[0].equals(frames.at(-1)))
  assert.equal(study.track.reduce((sum,k)=>sum+k.ticks,0),84)
  assert.equal(study.poses.length,40)
  assert.deepEqual([study.lift,study.peak,study.landing].map(i=>study.rows[i].id),[31,56,81])
  assert.equal(Math.max(...study.height),study.height[study.peak])
  for(const [i,{src}] of sheet.entries()){
    assert.equal(study.rows[i].id,src.id)
    assert.equal(study.poses[study.rows[i].index].id,src.key)
    assert.equal(study.height[i]>0,src.id>=31&&src.id<81)
    if(src.key!==src.id)assert(frames[i+1].equals(frames[i]))
  }
})
test('approved torso, arms and spear remain exact; only supporting legs receive sole compensation',()=>{
  for(const [i,{now}] of sheet.entries()){
    const buf=frames[i+1]
    const {j}=validate(supportFit(now),buf,order,study.height[i])
    for(const [key,k] of [['right','near'],['left','far'],['trunk','trunk'],['spear','spear']])
      j[key].forEach((q,n)=>assert(dist(q,now[k][n])<.001))
    assert(dist(j.shield,now.shield)<.001)
    for(const [a,b,c] of [[42,44,137],[37,39,138],[31,34,142],[25,28,141]]){
      assert(Math.abs(dist(pt(a,buf),pt(b,buf))-span(a,b))<.001)
      assert(Math.abs(dist(pt(b,buf),pt(c,buf))-span(b,c))<.001)
      assert(rotError(rot(c,buf)-rot(c),rot(b,buf)-rot(b))<.001,'floating guard')
    }
    assert(study.rows[i].soleAdjustment<=8)
    if(now.air)assert.equal(study.rows[i].soleAdjustment,0)
  }
})
test('reject the old F048 arm over pole, false F088 plant and F031 floor intersection',()=>{
  const check=(f,fn)=>{const i=f-20
    return fn(sheet[i].now,frames[i+1],study.height[i])}
  check(48,(p,raw,h)=>{
    const swap=order.slice()
    swap.splice(swap.indexOf(slot(136)),1)
    swap.splice(swap.indexOf(slot(51)),0,slot(136))
    assert.throws(()=>validate(p,raw,swap,h),/draw order/)
  })
  check(88,p=>{
    const onlyFront={...supportFit(p),rear:p.rear}
    assert.throws(()=>validate(onlyFront,bake(onlyFront),order,0),/Rear sole/)
  })
  check(31,(p,raw)=>assert.throws(()=>validate(p,raw,order,2.4),/foot clips/))
})
