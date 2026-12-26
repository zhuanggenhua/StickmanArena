// Pose sheet only. Read the dressed native rig. The former pose candidate is
// deliberately not an input to these coordinates.
const {pt,rot,span,ends}=require('../../rig-preview/spartan-28.cjs')
const {solve2}=require('../../rig-preview/motion-fit.cjs')
const {mapChain}=require('../../rig-preview/retarget.cjs')
const {blocks,adjustments}=require('./poses.cjs')
const run=Buffer.from(require('../../../../../assets/rigs/spartan_run.json').frames,'base64')
const add=([x,y],[u,v])=>[x+u,y+v],sub=([x,y],[u,v])=>[x-u,y-v]
const ray=(a,r)=>[r*Math.cos(a*Math.PI/180),r*Math.sin(a*Math.PI/180)]
const turn=([x,y],a)=>add(ray(a,x),ray(a+90,y))
const bearing=([x,y])=>Math.atan2(y,x)*180/Math.PI
const gripFraction=.58, length=ends[0]-ends[1]
function project(ref){
 const f=ref.key
 const [,y,lean]=blocks.find(row=>row[0]===f)
 // Screen left maps to model +X. Assign the weapon to the rig's right
 // shoulder explicitly. Neither path names nor screen order assign handedness.
 const chain=(name,root,lengths)=>mapChain(ref[name],root,lengths,
   {mirrorX:true,step:1,delta:adjustments[name][f]})
 const hip=[0,y],body=id=>add(hip,turn(sub(pt(id),pt(4)),lean))
 const headTurn=lean*.31
 const head=add(body(5),turn(sub(pt(140),pt(5)),headTurn))
 const shield=add(hip,turn(sub(pt(143,run),pt(4,run)),lean+rot(4)-rot(4,run)))
 const near=chain('near',body(31),[span(31,34),span(34,142)])
 const far=chain('far',body(25),[span(25,28),span(28,141)])
 const grip=near[2]
 const [tip,tail]=ref.spear
 const observed=bearing([tail[0]-tip[0],tip[1]-tail[1]])
 const pitch=f===59?0:observed
 const spear=[gripFraction,gripFraction-1].map(fraction=>add(grip,ray(pitch,length*fraction)))
 const air=f>=31&&f<81
 function leg(right){
   const ids=right?[42,44,137]:[37,39,138]
   const [u,v,w]=ids,root=add(hip,sub(pt(u),pt(4)))
   const raised=!right&&f>=81&&f<84
   // Native projected toe spans from the rig guide. Plant the toe at -5,
   // keeping the rear heel up as the shin approaches horizontal.
   const toe=right?15.55:12.73
   if(air)return chain(right?'front':'rear',root,[span(u,v),span(v,w),toe])
   const heel={91:78,93:60,95:44,97:32,99:24,102:22}
   const rearAngle=f<31?22:heel[f]??90
   const anchor=right?[61,-8]:sub([f<31?-43:-26,-5],ray(rearAngle,toe))
   const ankle=raised?(f===81?[-35,-34]:[-29,-21]):anchor
   const pts=solve2(root,[span(u,v),span(v,w)],ankle,-1)
   const angle=raised?113:right?Math.asin(3/toe)*180/Math.PI:rearAngle
   return [...pts,add(pts[2],ray(angle,toe))]
 }
 const neck=near[0].map((x,i)=>(x+far[0][i])/2)
 return {key:f,trunk:[head,neck,hip],headTurn,near,far,front:leg(true),rear:leg(false),shield,
   spear,pitch,observed,air,shieldOnBack:true,layers:['shield','far','body','head','near','shaft','fist']}
}
module.exports={project,gripFraction,length}
