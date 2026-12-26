// Target-only blocking in the 28 guard's coordinate system. Angles are in the
// image plane from +X. There are no editable shoulder or weapon socket positions.
// F, pelvis Y, pitch relative to guard, L upper/forearm,
// L and R ankle guides, L/R cuff pitch relative to planted feet.
const keys=[
 [20,-64,0,44.05,-19.44,-42,-9,71,-11,0,0],
 [23,-64,0,44.05,-19.44,-42,-9,71,-11,0,0],
 [26,-56,16,58,18,-42,-9,71,-11,0,0],
 [28,-45,29,75,40,-42,-9,71,-11,0,0],
 [30,-66,11,75,55,-42,-9,71,-11,0,0],
 [31,-74,5,74,57,-38,-10,62,-12,14,8],
 [33,-87,0,72,61,-26,-16,37,-12,35,17],
 [36,-92,-3,66,54,-17,-18,18,-11,51,34],
 [40,-92,-6,59,42,-19,-23,24,-20,42,34],
 [44,-92,-6,64,34,-16,-35,31,-42,54,46],
 [48,-92,-6,42,20,-17,-40,33,-48,54,46],
 [52,-92,-6,16,5,-17,-39,34,-49,54,46],
 [56,-92,-5,7,-4,-18,-35,32,-43,50,37],
 [60,-92,-3,1,-16,-17,-26,31,-35,43,35],
 [64,-92,-3,-5,-25,-16,-21,27,-29,40,30],
 [68,-92,-4,-2,-24,-16,-17,24,-22,40,28],
 [76,-92,-4,-3,-25,-15,-17,24,-22,40,28],
 [80,-92,-3,0,-23,-15,-17,25,-20,36,28],
 [81,-65,23,54,22,-37,-35,71,-11,38,0],
 [83,-54,32,68,33,-41,-18,71,-11,12,0],
 [85,-45,38,77,41,-42,-9,71,-11,0,0],
 [88,-43,39,76,14,-42,-9,71,-11,0,0],
 [91,-48,30,78,28,-42,-9,71,-11,0,0],
 [95,-59,16,58,12,-42,-9,71,-11,0,0],
 [99,-64,0,44.05,-19.44,-42,-9,71,-11,0,0],
 [103,-64,0,44.05,-19.44,-42,-9,71,-11,0,0]
]
function target(f,src){
 const {angles,interpolate}=require('../rig-preview/motion-fit.cjs')
 // Mirror each observed segment once into the right-facing bind plane.
 // The guard transitions are the only unobserved part of this chain.
 const measured=angles(src.near.map(([x,y])=>[-x,y]))
 // The 28 helmet projects farther behind the neck than the source head.
 // Swing both links together so the wrist clears it without folding the elbow.
 const helmet=f<=80?Math.max(0,Math.min(1,(f-52)/4))*-12:0
 const guard=[174.45,97.31]
 const blend=Math.max(0,Math.min(1,(f-23)/5,(99-f)/7))
 const right=interpolate(guard,measured.map((a,j)=>guard[j]+((a-guard[j]+540)%360-180)+helmet),blend)
 const i=keys.findLastIndex(k=>k[0]<=f),a=keys[i],b=keys[i+1]||a
 const u=b===a?0:(f-a[0])/(b[0]-a[0])
 const base=a.slice(1).map((x,j)=>x+(b[j+1]-x)*u)
 return [...base.slice(0,2),...right,...base.slice(2)]
}
// Unlock the far ankle only in flight. Roll through the straight leg,
// fold the knee forward, then extend for the landing cut at F081.
const lift=[[31,134,87],[33,105,96],[36,86,116],[40,73,127],[44,63,135],
  [52,57,141],[56,58,139],[60,64,134],[68,75,127],[80,80,118]]
function airborneLeft(f){
 const i=lift.findLastIndex(k=>k[0]<=f),a=lift[i],b=lift[i+1]||a
 return a.slice(1).map((angle,k)=>a===b?angle:angle+(b[k+1]-angle)*(f-a[0])/(b[0]-a[0]))
}
module.exports={target,keys,airborneLeft}
