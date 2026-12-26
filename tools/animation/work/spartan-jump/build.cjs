const assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path')
const {trace}=require('./trace.cjs')
const {target,airborneLeft}=require('./poses.cjs')
const preview=require('../rig-preview/preview.cjs').equipped('spartan')
const {pose28,pt,rot,arm,foot,angle,modelPerHeight,margin,ends}=require('../rig-preview/spartan-28.cjs')
// During recovery the tip lifts away from the ground even as the spear
// steepens. Estimate this distance in shaft lengths, then fade to native Idle.
function recoveryClearance(src,blend){
  const [tip,butt]=src.spear
  const scale=(ends[0]-ends[1])/Math.hypot(tip[0]-butt[0],tip[1]-butt[1])
  const support=Math.max(src.frontLeg.at(-1)[1],src.nearLeg.at(-1)[1])
  const idle=-pt(136)[1]-ends[0]*Math.sin(rot(136)*Math.PI/180)
  return Math.max(margin,(support-tip[1])*scale*blend+idle*(1-blend))
}
function pose(f,src,lift){
  const rest=f<=23||f>=99
  const [tip,butt]=src.spear
  const measured=angle([butt[0]-tip[0],tip[1]-butt[1]])
  const blend=Math.min(1,(f-23)/5,(99-f)/7)
  const slope=rot(136)+(measured-rot(136))*Math.max(0,blend)
  const sample=pose28({values:target(f,src),keepReach:true,slope,lift,rest,backShield:!rest,
    minClearance:f>=90&&!rest?recoveryClearance(src,blend):margin,
    freeLeg:lift>0?airborneLeft(f):null})
  return {...sample,audit:{...sample.audit,measured,blend:Math.max(0,blend)}}
}
const poses=[],track=[],rows=[],height=[],frames=[],orders=[]
const file=path.join(__dirname,'study.js')
for(let f=20;f<=103;f++){
  assert(fs.existsSync(path.join(__dirname,'reference',f+'.webp')))
  const u=(f-30.8)/(81-30.8)
  const lift=f>=31&&f<81?+(4*u*(1-u)*151).toFixed(3):0
  const src=trace(f),{raw,order,joints,audit}=pose(f,src,lift)
  frames.push(raw);orders.push(order)
  if(!frames.at(-2)?.equals(raw)){
    poses.push({id:f,joints})
    track.push({index:poses.length-1,ticks:0})
  }
  track.at(-1).ticks++
  rows.push({id:f,index:poses.length-1,src,audit})
  height.push(lift)
}
const motion={frames:Buffer.concat(frames).toString('base64'),orders,seconds:frames.length/60,loop:false}
preview.validateMotion(motion)
const study={modelPerHeight,label:'斯巴达舞装 · 001 原地跳',poses,track,rows,height,lift:11,peak:36,landing:61,closeCrop:.50}
if(require.main===module){
  const {measureArms,verifyArms}=require('./verify-arms.cjs')
  const prefix='window.STUDY='
  if(process.argv[2]==='--capture'){
    verifyArms(rows,motion)
    const body=preview.capture(motion,process.argv[3],process.argv[4])
    fs.writeFileSync(file,prefix+JSON.stringify({...study,body})+';\n')
  }else{
    const audit=measureArms(rows,motion)
    console.log('Withdrawn reference only. Checking archived data, not accepting a motion.',audit)
    assert.equal(audit.peakFrame,48)
    assert(audit.maxCovered>.15,'Archive no longer reproduces the rejected grip')
    const {body,...saved}=JSON.parse(fs.readFileSync(file,'utf8').trim().slice(prefix.length,-1))
    assert.deepEqual(saved,study)
    preview.check(body,motion)
  }
  console.log('Spartan 001 · '+poses.length+' poses / '+rows.length+' samples')
}
module.exports={study,motion,pt,rot,arm,foot}
