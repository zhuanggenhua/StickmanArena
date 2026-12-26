const assert=require('node:assert/strict')
const {solve2,bend,angles,fitWeapon,auditWeapon}=require('./motion-fit.cjs')
const modelPerHeight=1.9
const ends=[205,-96], margin=5
const idle=require('../../../../assets/rigs/spartan_idle.json')
const run=require('../../../../assets/rigs/spartan_run.json')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const stride=rig.bones*24
const neutral=Buffer.from(idle.frames,'base64').subarray(0,stride)
const running=Buffer.from(run.frames,'base64')
const add=([x,y],[u,v])=>[x+u,y+v],sub=([x,y],[u,v])=>[x-u,y-v]
const rad=Math.PI/180
const ray=(a,r)=>[r*Math.cos(rad*a),r*Math.sin(rad*a)]
const turn=([x,y],a)=>add(ray(a,x),ray(a+90,y))
const angle=([x,y])=>Math.atan2(y,x)/rad
const length=p=>Math.hypot(...p)
const pt=(id,buf=neutral)=>[16,20].map(n=>buf.readFloatLE(id*24+n))
const rot=(id,buf=neutral)=>angle([0,4].map(n=>buf.readFloatLE(id*24+n)))
const foot={legL:[37,39,138],legR:[42,44,137]}
const arm={right:[31,34,142],left:[25,28,141]}
const span=(i,j)=>length(sub(pt(i),pt(j)))
const slot=node=>rig.parts.findIndex(p=>p.node===node)
// The running track uses two grips. A free balancing arm belongs behind
// the chest, not on top of the arm that holds the weapon.
const backShieldOrder=(()=>{
  const far=[52,54,141].map(slot),near=[136,51,53,142].map(slot)
  const middle=idle.orders[0].filter(i=>![slot(143),...far,...near].includes(i))
  return [slot(143),...far,...middle,...near]
})()

// Both input arms come from an independent pose board. Shoulders and attachment
// points are exclusively derived from the equipped player's neutral matrices.
function pose28({values,slope,lift,rest,backShield,freeLeg,shieldTarget,minClearance=margin,keepReach=false}){
  assert(minClearance>=margin,'Cannot relax the stage floor')
  assert(!(backShield&&shieldTarget),'A back-mounted shield cannot drive the hand')
  const air=lift>0
  const ground=lift*modelPerHeight
  const raw=Buffer.from(neutral)
  const order=backShield?backShieldOrder:idle.orders[0]
  const [y,pitch,ru,rl,lu,ll,lx,ly,rx,ry,lt,rt]=values
  const pelvis=[0,y],joints={guard:!backShield,air}
  // Left-multiply the original world matrices by rotation and translation only.
  function move(root,dest,a,...bones){
    const map=p=>add(dest,turn(sub(p,pt(root)),a))
    for(const id of bones){
      const basis=[0,8].flatMap(n=>turn([0,4].map(k=>neutral.readFloatLE(24*id+n+k)),a))
      if(!rest)[...basis,...map(pt(id))].forEach((x,k)=>raw.writeFloatLE(x,id*24+4*k))
    }
    return map
  }
  const torso=move(4,pelvis,pitch,4,139)
  move(5,torso(pt(5)),pitch*.31,5,140)
  const at=id=>pt(id,raw)
  for(const [side,[upper,lower,palm]] of Object.entries(arm)){
    const shoulder=torso(pt(upper))
    let [a,b]=side==='right'?[ru,rl]:[lu,ll]
    let elbow=add(shoulder,ray(a,span(upper,lower)))
    let hand=add(elbow,ray(b,span(lower,palm)))
    if(side==='left'&&shieldTarget&&!rest){
      const branch=bend([upper,lower,palm].map(id=>pt(id)))
      const solved=solve2(shoulder,[span(upper,lower),span(lower,palm)],shieldTarget,branch)
      elbow=solved[1]
      hand=solved[2]
      const directions=angles(solved)
      a=directions[0]
      b=directions[1]
    }
    if(side==='right'&&!rest){
      const fitted=fitWeapon([shoulder,elbow,hand],{pitch:slope,ends,ground,margin:minClearance,keepReach})
      if(fitted[2]!==hand){
        elbow=fitted[1]
        hand=fitted[2]
        const directions=angles(fitted)
        a=directions[0]
        b=directions[1]
      }
    }
    move(upper,shoulder,a-angle(sub(pt(lower),pt(upper))),upper,upper-1)
    move(lower,elbow,b-angle(sub(pt(palm),pt(lower))),lower,lower-1,palm)
    joints[side]=[at(upper),at(lower),at(palm)]
    assert(length(sub(at(upper),shoulder))<.001)
    assert(length(sub(at(palm),hand))<(rest ? .02 : .001))
  }
  for(const [side,[upper,lower,ankle]] of Object.entries(foot)){
    const left=side==='legL'
    const root=add(pelvis,sub(pt(upper),pt(4)))
    let dest=left?[lx,ly]:[rx,ry],knee
    if(left&&freeLeg){
      const [thigh,calf]=freeLeg
      knee=add(root,ray(thigh,span(upper,lower)))
      dest=add(knee,ray(calf,span(lower,ankle)))
    }else{
      knee=solve2(root,[span(upper,lower),span(lower,ankle)],dest,left?1:-1)[1]
    }
    move(upper,root,angle(sub(knee,root))-angle(sub(pt(lower),pt(upper))),upper,upper-1)
    move(lower,knee,angle(sub(dest,knee))-angle(sub(pt(ankle),pt(lower))),lower,lower-1)
    move(ankle,dest,left?lt:rt,ankle)
    const toe=add(at(ankle),ray(left?135+lt:45+rt,left?12.73:15.55))
    joints[side]=[at(upper),at(lower),at(ankle),toe]
  }
  const grip=at(142)
  move(136,grip,slope-rot(136),136)
  const delta=pitch+rot(4)-rot(4,running)
  const socket=add(pelvis,turn(sub(pt(143,running),pt(4,running)),delta))
  if(backShield)move(143,socket,delta+rot(143,running)-rot(143),143)
  else move(143,at(141),0,143)
  joints.shield=at(143)
  if(shieldTarget)assert(length(sub(joints.shield,shieldTarget))<.001,'Shield target lost')
  joints.spear=ends.map(r=>add(at(136),ray(rot(136,raw),r)))
  joints.trunk=[at(5),add(at(25),sub(at(31),at(25)).map(v=>v*.5)),at(4)]
  assert(length(sub(grip,at(136)))<.001)
  assert.equal(order[0]===slot(143),backShield)
  const audit=auditWeapon({shaft:joints.spear,grip,ground,pitch:slope,margin:minClearance})
  return {raw,order,joints,audit}
}
module.exports={pose28,pt,rot,arm,foot,angle,span,modelPerHeight,margin,ends}
