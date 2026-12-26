// Projected distances, measured in each drawing's own coordinates. No rig poses
// are inferred from these checks. Compare angles only after mapping the facing.
const assert=require('node:assert/strict')
const {armShape}=require('./arm-audit.cjs')
const sub=([x,y],[u,v])=>[x-u,y-v]
const dot=([x,y],[u,v])=>x*u+y*v
const norm=a=>Math.hypot(...a)
const angle=v=>Math.atan2(v[1],v[0])*180/Math.PI
const difference=(a,b)=>Math.abs((a-b+540)%360-180)
function axis([tip,tail],point){
  const v=sub(tail,tip),d=sub(point,tip),length=norm(v)
  assert(length>0,'Missing weapon axis')
  return {ratio:dot(v,d)/(length*length),distance:(v[0]*d[1]-v[1]*d[0])/length}
}
function heading(points,sign){
  return points.slice(1).map((p,i)=>{
    const [x,y]=sub(p,points[i])
    return angle([x*sign,y])
  })
}
function segmentDistance(p,a,b){
  const v=sub(b,a),d=sub(p,a)
  const t=Math.min(1,Math.max(0,dot(d,v)/dot(v,v)))
  return norm(sub(d,[t*v[0],t*v[1]]))
}
// Sample the shaft centreline outside the local fist. The diagram paints
// opaque stroke envelopes in recorded order. Final mesh coverage is a separate
// runtime measurement. An arm in front of the shaft cannot hide in a grip check.
function hiddenShaft(p){
  const layers=p.layers,shaft=layers.indexOf('shaft')
  assert(shaft>=0&&(layers.includes('near')||layers.includes('forearm'))&&layers.includes('fist'),'Missing contact layers')
  const blockers=['near','far','forearm'].filter(k=>layers.indexOf(k)>shaft).map(k=>k==='forearm'?[p.near[1],...p.near.slice(1)]:p[k])
  const [a,b]=p.spear,delta=sub(b,a),length=norm(delta)
  let count=0
  for(let i=.5;i<length;i++){
    const x=a.map((v,k)=>v+delta[k]*i/length)
    if(norm(sub(x,p.near[2]))<=6)continue
    if(blockers.some(k=>(k[0]!==k[1]&&segmentDistance(x,k[0],k[1])<=5)||
        segmentDistance(x,k[1],k[2])<=5 ||
        (norm(sub(k[2],x))<=23&&segmentDistance(x,k[1],k[2])<=8)))count++
  }
  return count
}
function measure(src,p){
  const ref=axis(src.spear,src.near[2]),grip=axis(p.spear,p.near[2])
  const a=heading(src.near,-1),b=heading(p.near,1)
  const from=armShape(src.near.map(([x,y])=>[-x,y])),to=armShape(p.near)
  const headingError=a.map((v,i)=>difference(v,b[i]))
  const tip=p.spear[0],tail=p.spear[1]
  const tipAlong=heading([src.spear[1],src.spear[0]],-1)[0]
  const pitch=angle(sub(tip,tail))
  // In actor space +x points toward the spearhead. Positive means solid
  // helmet below the pole. The rear plume is a separate depth plane.
  const crownGap=-axis(p.spear,p.trunk[0]).distance-42-3.75
  return {sourceRatio:ref.ratio,ratio:grip.ratio,sourceMiss:Math.abs(ref.distance),
    miss:Math.abs(grip.distance),headingError,pitchError:difference(tipAlong,pitch),
    bendError:difference(from.bend,to.bend),reachError:Math.abs(from.reach-to.reach),
    reversesElbow:Math.abs(from.bend)>8&&from.bend*to.bend<0,
    hidden:hiddenShaft(p),crownGap,tipGap:-5-tip[1],buttGap:-5-tail[1],
    freeGap:segmentDistance(p.far[2],tip,tail)}
}
module.exports={measure,axis,heading,hiddenShaft}
