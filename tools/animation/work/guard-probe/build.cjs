// Controlled motion for solver validation, not a registered combat skill.
// The board specifies grip-independent shield landmarks in stage coordinates.
// No footwork, camera motion, foreign actor or source sprite.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {pose28,pt,rot,modelPerHeight}=require('../rig-preview/spartan-28.cjs')
const {interpolate,reduceKeys,angles}=require('../rig-preview/motion-fit.cjs')
const preview=require('../rig-preview/preview.cjs').equipped('spartan')
const right=angles([31,34,142].map(n=>pt(n)))
const left=angles([25,28,141].map(n=>pt(n)))
const guard=[pt(4)[1],0,...right,...pt(143),rot(136)]
// tick, hip Y, torso angle, right arm angles, left shield centre XY, shaft pitch.
// A measured neutral, an authored raise and hold, impulse, settling and release.
const board=[
 [0,guard],[5,guard],
 [10,[-57,6,164,88,73,-132,12]],
 [18,[-58,12,146,74,83,-155,19]],
 [24,[-58,12,146,74,83,-155,19]],
 [27,[-47,-4,175,106,53,-149,22]],
 [32,[-51,4,164,94,69,-145,20]],
 [40,[-58,11,152,83,81,-154,17]],
 [47,[-58,11,152,83,81,-154,17]],
 [55,[-59,5,164,89,75,-136,11]],
 [64,guard],[71,guard]
]
const last=board.at(-1)[0]
function target(t){
  const i=board.findIndex(([f])=>f>=t)
  if(!i||board[i][0]===t)return board[i][1]
  const [a,first]=board[i-1],[b,second]=board[i],u=(t-a)/(b-a)
  return interpolate(first,second,u*u*(3-2*u))
}
function solve(values,t){
  const [hip,turn,upper,lower,x,y,slope]=values
  return pose28({values:[hip,turn,upper,lower,...left,...pt(138),...pt(137),0,0],
    shieldTarget:[x,y],slope,rest:t<=5||t>=64,lift:0,backShield:false})
}
function errors(a,b){
  const entries={}
  for(const name of ['trunk','right','left','legR','legL','spear','shield']){
    const pts=p=>name==='shield'?[p.shield]:p[name]
    entries[name]=Math.max(...pts(a).map(([x,y],i)=>Math.hypot(x-pts(b)[i][0],y-pts(b)[i][1])))
  }
  return entries
}
const max=fields=>Math.max(...Object.values(fields))
const dense=Array.from({length:last+1},(_,t)=>target(t))
const source=dense.map((v,t)=>solve(v,t).joints)
const anchors=board.map(([f])=>f)
const tolerance=1.5
const measure=(v,t)=>max(errors(solve(v,t).joints,source[t]))
// Refine on quarter frames: at 24.5 the integer-only fit misses the
// impact by more than 3 units even when ticks 24 and 25 are both kept.
const grid=4
const reference=Array.from({length:last*grid+1},(_,i)=>target(i/grid))
const selected=reduceKeys(reference,anchors.map(t=>t*grid),(v,i)=>{
  const t=i/grid
  return max(errors(solve(v,t).joints,solve(reference[i],t).joints))
},tolerance*.9).map(i=>i/grid)
const channels=selected.map(t=>[t,...target(t)])
function replay(t,keys=channels){
  const i=keys.findIndex(([time])=>time>=t)
  assert(i>=0 && t>=keys[0][0],'Outside key range')
  const [b,...to]=keys[i]
  if(b===t)return to
  const [a,...from]=keys[i-1]
  return interpolate(from,to,(t-a)/(b-a))
}
const unrefined=board.map(([t,v])=>[t,...v])
const rows=[],track=[],poses=[],orders=[],raw=[],height=dense.map(()=>0)
let midpointMax=0,initialMax=0
for(let t=0;t<=last;t++){
  const sample=solve(replay(t),t)
  const {joints,audit}=sample
  const residuals=errors(joints,source[t])
  assert(max(residuals)<=tolerance)
  initialMax=Math.max(initialMax,measure(replay(t,unrefined),t))
  if(t>0){
    const half=t-.5
    const reference=solve(target(half),half).joints
    const candidate=solve(replay(half),half).joints
    midpointMax=Math.max(midpointMax,max(errors(candidate,reference)))
  }
  if(!sample.raw.equals(raw.at(-1)||Buffer.alloc(0))){
    poses.push({id:t,joints})
    track.push({index:poses.length-1,ticks:0})
  }
  track.at(-1).ticks++
  rows.push({id:t,index:poses.length-1,goal:source[t],residuals,audit})
  orders.push(sample.order)
  raw.push(sample.raw)
}
assert(midpointMax<=tolerance)
const motion={frames:Buffer.concat(raw).toString('base64'),orders,seconds:raw.length/60,loop:false}
preview.validateMotion(motion)
const report={count:rows.length,keys:selected.length,initialMax,midpointMax,
  maxError:Math.max(...rows.map(r=>max(r.residuals))),clearance:Math.min(...rows.map(r=>r.audit.clearance))}
const study={channels,label:'斯巴达 · 举盾压矛验证',modelPerHeight,rows,track,poses,height,selected,anchors,report,closeCrop:.52}
if(require.main===module){
  const file=path.join(__dirname,'study.js'),prefix='window.STUDY='
  console.log(report)
  if(process.argv[2]==='--capture'){
    const body=preview.capture(motion,process.argv[3],process.argv[4])
    fs.writeFileSync(file,prefix+JSON.stringify({...study,body})+';\n')
  }else{
    const {body,...saved}=JSON.parse(fs.readFileSync(file,'utf8').trim().slice(prefix.length,-1))
    assert.deepEqual(saved,study)
    preview.check(body,motion)
  }
}
module.exports={study,motion,solve,target,replay,errors,tolerance}
