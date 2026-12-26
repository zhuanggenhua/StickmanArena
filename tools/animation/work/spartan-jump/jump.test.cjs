const {test}=require('node:test')
const assert=require('node:assert/strict')
const {study,motion,rot,pt}=require('./build.cjs')
const {trace,keys}=require('./trace.cjs')
const preview=require('../rig-preview/preview.cjs').equipped('spartan')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const idle=require('../../../../assets/rigs/spartan_idle.json')
const run=require('../../../../assets/rigs/spartan_run.json')
const raw=Buffer.from(motion.frames,'base64'),stride=rig.bones*24
const running=Buffer.from(run.frames,'base64')
const frame=i=>raw.subarray(i*stride,(i+1)*stride)
const slot=id=>rig.parts.findIndex(p=>p.node===id)
const distance=([x,y],[a,b])=>Math.hypot(x-a,y-b)
function relative(node,buf){
  const [x,y]=pt(node,buf),[a,b]=pt(4,buf),t=rot(4,buf)*Math.PI/180
  return [(x-a)*Math.cos(t)+(y-b)*Math.sin(t),(y-b)*Math.cos(t)-(x-a)*Math.sin(t)]
}
test('the 28 player rejects costume substitutions, scaling and changed guard',()=>{
  assert.throws(()=>preview.validateMotion({...motion,parts:rig.parts}),/only supply poses/)
  const changed=Buffer.from(raw)
  changed.writeFloatLE(0,stride*42+136*24)
  assert.throws(()=>preview.validateMotion({...motion,frames:changed.toString('base64')}),/bind shape/)
  const first=Buffer.from(raw)
  first.writeFloatLE(1,24*4+16)
  assert.throws(()=>preview.validateMotion({...motion,frames:first.toString('base64')}),/Idle/)
  assert(frame(0).equals(frame(83)))
  assert.deepEqual(motion.orders.at(-1),idle.orders[0])
})
test('source exposures, vertical root, airborne separation and planted feet',()=>{
  const {rows,lift,peak,landing,height}=study
  assert.equal(keys.length,35)
  assert.equal(trace(89).key,88)
  assert.equal(trace(90).measured,true)
  assert.deepEqual(trace(90).near[2],[1094,616])
  assert(keys.every(k=>k.length===39))
  assert.deepEqual([lift,peak,landing].map(t=>rows[t].id),[31,56,81])
  assert.equal(height[peak],Math.max(...height))
  for(const [i,{id,src}] of rows.entries()){
    assert.equal(id,i+20)
    assert.deepEqual(src,trace(id))
    const buf=frame(i)
    assert.equal(pt(4,buf)[0],0)
    assert.equal(height[i]>0,id>=31&&id<81)
    if(id<31||id>=81)assert.deepEqual(pt(137,buf),pt(137))
    if(id<31||id>=85)assert.deepEqual(pt(138,buf),pt(138))
    if(id>=44&&id<=80){
      assert(pt(137,buf)[0]-pt(138,buf)[0]>23,'ankles merged at '+id)
      assert(pt(44,buf)[0]-pt(39,buf)[0]>21,'knees merged at '+id)
    }
    if(id>=60&&id<=80)assert(pt(5,buf)[0]-pt(142,buf)[0]>30,'raised hand hidden by head')
  }
})
test('both shoulder chains follow chest, the right hand grips the spear and shield follows socket',()=>{
  for(const [i,{id,index}] of study.rows.entries()){
    const b=frame(i),joints=study.poses[index].joints
    const guard=id<=23||id>=99
    assert.equal(motion.orders[i][0]===slot(143),!guard)
    if(guard)assert.deepEqual(pt(143,b),pt(141,b))
    else assert(distance(relative(143,b),relative(143,running))<.001)
    for(const [side,chain] of [['right',[31,34,142]],['left',[25,28,141]]]){
      assert.deepEqual(chain.map(j=>pt(j,b)),joints[side])
      assert(distance(relative(chain[0],b),relative(chain[0],frame(0)))<.001)
      for(let n=1;n<=2;n++){
        const len=buf=>distance(pt(chain[n-1],buf),pt(chain[n],buf))
        assert(Math.abs(len(b)-len(frame(0)))<.001)
      }
    }
    assert.deepEqual(pt(136,b),pt(142,b))
    // At lift > 0 the actor-local tip may legitimately pass below its origin.
    assert(joints.spear.every(q=>study.height[i]*1.9-q[1]>=5-.0001))
  }
})

test('raw spear matrix follows the mirrored observation outside the two guard blends',()=>{
  for(let f=28;f<=92;f++){
    const [tip,butt]=trace(f).spear
    const expected=Math.atan2(tip[1]-butt[1],Math.abs(tip[0]-butt[0]))*180/Math.PI
    const measured=rot(136,frame(f-20))
    assert(Math.abs(expected-measured)<.001,'pitch changed at F'+f)
  }
  const airborne=study.rows[36-20],grounded=study.rows[88-20]
  // F036 shoulder and both mirrored directions determine the grip height.
  const src=trace(36).near
  const dy=(a,b)=> (b[1]-a[1])/distance(a,b)
  const gripY=pt(31,frame(16))[1]+distance(pt(31),pt(34))*dy(src[0],src[1])
    +distance(pt(34),pt(142))*dy(src[1],src[2])
  const expectedGap=study.height[16]*1.9-gripY-205*dy(...trace(36).spear.slice().reverse())
  assert(Math.abs(airborne.audit.clearance-expectedGap)<.001)
  assert(study.poses[airborne.index].joints.spear[0][1]>30)
  assert(Math.abs(grounded.audit.clearance-5)<.001)
  assert(pt(142,frame(68))[1]<-66)
})

test('reject the previous actor-local clamp even though it clears the world floor',()=>{
  const {auditWeapon}=require('../rig-preview/motion-fit.cjs')
  for(const [f,oldAngle] of [[36,26.7],[88,9.3]]){
    const i=f-20, grip=pt(142,frame(i)),a=oldAngle*Math.PI/180
    const shaft=[205,-96].map(r=>[grip[0]+r*Math.cos(a),grip[1]+r*Math.sin(a)])
    assert.throws(()=>auditWeapon({shaft,grip,ground:study.height[i]*1.9,
      pitch:study.rows[i].audit.measured,margin:5}),/angle drift/)
  }
})

test('the tip begins rising at F091, independently of its downward pitch',()=>{
  const gap=f=>{
    const buf=frame(f-20)
    return -pt(136,buf)[1]-205*Math.sin(rot(136,buf)*Math.PI/180)
  }
  assert.equal(trace(97).measured,true)
  assert.equal(trace(98).key,97)
  assert(Math.abs(gap(90)-5)<.001)
  for(const f of [91,92]){
    // F091 support Y 653 and tip Y 647. The measured shaft spans (205,-70).
    assert(Math.abs(gap(f)-6*301/Math.hypot(205,70))<.001)
  }
  for(const f of [93,95,97])assert(gap(f)>gap(f-1))
  assert(gap(97)>gap(98)&&gap(98)>gap(99))
})

test('withdrawn take passes same-arm overlap but the actual meshes cover the pole outside the fist',()=>{
  const {verifyArms,measureArms,checkArm}=require('./verify-arms.cjs')
  const stats=measureArms(study.rows,motion)
  assert(stats.maxFold<.25)
  assert.throws(()=>checkArm(study.rows[68],frame(68),run.orders[0]),/draw order/)
  assert.equal(stats.peakFrame,48)
  assert(stats.maxCovered>.15)
  assert.throws(()=>verifyArms(study.rows,motion),/Shaft hidden outside grip at F48/)
  const order=motion.orders[28].filter(id=>id!==slot(136))
  order.push(slot(136))
  assert.equal(checkArm(study.rows[28],frame(28),order).covered,0)
})

test('reject the former folded F048 pose even with a valid spear grip and floor clearance',()=>{
  const {pose28}=require('../rig-preview/spartan-28.cjs')
  const {target,airborneLeft}=require('./poses.cjs')
  const {compareArm}=require('../rig-preview/arm-audit.cjs')
  const {checkArm,checkOverlap}=require('./verify-arms.cjs')
  const row=study.rows[28],values=target(48,row.src)
  values.splice(2,2,191,18)
  const old=pose28({values,slope:row.audit.measured,lift:study.height[28],
    backShield:true,freeLeg:airborneLeft(48)})
  assert(old.audit.clearance>5&&old.audit.gripError<.001)
  assert.throws(()=>checkArm(row,old.raw,old.order),/reach drift/)
  assert.throws(()=>checkOverlap(old.raw,old.order),/hide the upper arm/)
  // Same reach on the wrong side of the elbow is also a failure.
  const ref=[[0,0],[1,1],[2,0]],flip=[[0,0],[1,-1],[2,0]]
  assert.throws(()=>compareArm(ref,flip,{reachTolerance:.04,bendTolerance:.001}),/bend drift/)
})

test('the comparison keeps the original timeline, outfit and old failure visible',()=>{
  const fs=require('node:fs')
  const content=fs.readFileSync(require.resolve('./before-arms.js'),'utf8').trim()
  const prefix='window.BEFORE_ARMS='
  assert(content.startsWith(prefix))
  const old=JSON.parse(content.slice(prefix.length,-1))
  assert.equal(old.body.binding.rig,rig.rig)
  assert.deepEqual(old.rows.map(r=>r.src),study.rows.map(r=>r.src))
  assert.deepEqual(old.height,study.height)
  const {armShape}=require('../rig-preview/arm-audit.cjs')
  for(const i of [28,29,62]){
    const reach=s=>armShape(s.poses[s.rows[i].index].joints.right).reach
    assert(reach(old)<.1&&reach(study)>(i===62 ? .45 : .99))
  }
  for(const side of ['l','r']){
    assert.equal(old.body[side].length,84)
    for(const index of old.body[side])assert(old.body.images[index])
  }
})
