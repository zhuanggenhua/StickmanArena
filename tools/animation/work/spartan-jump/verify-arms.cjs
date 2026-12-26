const path=require('node:path')
const assert=require('node:assert/strict')
const {compareArm,checkPlanes,coverageReader}=require('../rig-preview/arm-audit.cjs')
const {pt}=require('../rig-preview/spartan-28.cjs')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const dir=path.resolve(__dirname,'../../../../assets/rigs/spartan')
const coverage=coverageReader(rig,dir,2)
const slots=nodes=>nodes.map(node=>rig.parts.findIndex(p=>p.node===node))
const layers=[[143],[52,54,141],[2,5,139,140],[51],[53],[142]].map(slots)
const [shaft]=slots([136])
const limbs=slots([51,53,142,52,54,141])

function checkOverlap(raw,order){
  const [upper,lower,cuff]=slots([51,53,142])
  const fold=coverage(raw,order,upper,[lower,cuff])
  // Some overlap at the elbow is normal. The former F048 was over 75%.
  assert(fold<.25,'Forearm and cuff hide the upper arm: '+fold)
  return fold
}

function checkArm(row,raw,order){
  const f=row.id
  if(f<24||f>=99)return
  checkPlanes(order,layers)
  const arm=[31,34,142].map(id=>pt(id,raw))
  let shape
  if(f>=28&&f<=92){
    const ref=row.src.near.map(([x,y])=>[-x,y])
    shape=compareArm(ref,arm,{reachTolerance:.04,bendTolerance:.001})
  }
  const fold=checkOverlap(raw,order)
  const covered=coverage(raw,order,shaft,limbs,{point:arm[2],radius:6})
  return {shape,fold,covered}
}
function measureArms(rows,motion){
  const frames=Buffer.from(motion.frames,'base64')
  const stride=rig.bones*24
  let maxFold=0,maxReachError=0,maxBendError=0,maxCovered=0,peakFrame=null
  for(const [i,row] of rows.entries()){
    try{
      const result=checkArm(row,frames.subarray(i*stride,(i+1)*stride),motion.orders[i])
      if(!result)continue
      maxFold=Math.max(maxFold,result.fold)
      if(result.covered>maxCovered){maxCovered=result.covered;peakFrame=row.id}
      if(!result.shape)continue
      maxReachError=Math.max(maxReachError,result.shape.reachError)
      maxBendError=Math.max(maxBendError,result.shape.bendError)
    }catch(error){throw new Error('Spartan F'+row.id+' '+error.message,{cause:error})}
  }
  return {maxFold,maxReachError,maxBendError,maxCovered,peakFrame}
}
function verifyArms(rows,motion){
  const audit=measureArms(rows,motion)
  // Single grip, pole facing the camera. A trace of raster edge overlap is
  // allowed outside the fist. Moving every arm layer behind it is insufficient:
  // the separate fist must still be checked in the contact sheet and render.
  assert(audit.maxCovered<=.01,'Shaft hidden outside grip at F'+audit.peakFrame+': '+audit.maxCovered)
  return audit
}
module.exports={checkArm,checkOverlap,measureArms,verifyArms}
