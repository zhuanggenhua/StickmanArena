// Fixed-length two-link fitting. Axes are model pixels (+Y down), angles degrees.
// A stage lift moves the ground DOWN in actor coordinates. It is never baked
// into the actor, nor estimated from camera motion or the source crop.
const assert=require('node:assert/strict')
const rad=Math.PI/180
const diff=([x,y],[a,b])=>[x-a,y-b]
const norm=v=>Math.hypot(...v)
const bearing=([x,y])=>Math.atan2(y,x)/rad
const cross=([x,y],[a,b])=>x*b-y*a

// The elbow side is chosen from the observed chain, not screen handedness.
function bend([root,elbow,wrist]){
  const sign=Math.sign(cross(diff(wrist,root),diff(elbow,root)))
  assert(sign,'Straight chain requires a neighboring bend observation')
  return sign
}
function solve2(root,lengths,goal,side){
  const [a,b]=lengths,[x,y]=diff(goal,root),d=Math.hypot(x,y)
  assert(Math.abs(side)===1&&a>0&&b>0&&d>0&&d>=Math.abs(a-b)-1e-8&&d<=a+b+1e-8,
    'Target outside fixed two-link reach')
  const along=(a*a-b*b+d*d)/(2*d)
  const h=side*Math.sqrt(Math.max(0,a*a-along*along))
  return [root,[root[0]+(x*along-y*h)/d,root[1]+(y*along+x*h)/d],goal]
}
function angles([a,b,c]){
  return [bearing(diff(b,a)),bearing(diff(c,b))]
}
function fitWeapon(chain,{pitch,ends,ground,margin,elbowWeight=.4,keepReach=false}){
  const [root,guide,hand]=chain
  assert(ends.length===2&&ends[0]>0&&ends[1]<0&&margin>=0&&elbowWeight>=0)
  const limit=ground-margin-Math.max(...ends.map(r=>r*Math.sin(pitch*rad)))
  assert(Number.isFinite(limit),'Need a finite ground and pitch')
  if(hand[1]<=limit)return chain
  const lengths=[norm(diff(guide,root)),norm(diff(hand,guide))]
  const side=bend(chain),dy=limit-root[1]
  if(keepReach){
    // Rotate the entire bent chain to clear the floor on its trailing side.
    // Keeping shoulder-wrist distance also preserves elbow flexion.
    const dx2=norm(diff(hand,root))**2-dy*dy
    assert(dx2>=0,'Cannot keep the observed arm reach above the floor')
    return solve2(root,lengths,[root[0]-Math.sqrt(dx2),limit],side)
  }
  const outside=(lengths[0]+lengths[1])**2-dy*dy
  assert(outside>=0,'No room for both weapon ends')
  const hi=Math.sqrt(outside),lo=Math.sqrt(Math.max(0,(lengths[0]-lengths[1])**2-dy*dy))
  // Ground contact consumes only Y. Minimize the remaining X and elbow error
  // on each reachable interval. No free shoulder, weapon slip, or bone scaling.
  let best
  function evaluate(offset){
    if(offset===0&&dy===0)return Infinity
    const x=root[0]+offset
    const pose=solve2(root,lengths,[x,limit],side)
    const score=(x-hand[0])**2+elbowWeight*norm(diff(pose[1],guide))**2
    if(!best||score<best.score)best={score,pose}
    return score
  }
  for(const sign of [-1,1]){
    const step=(hi-lo)/24
    let local=lo,min=Infinity
    for(let i=0;i<=24;i++){
      const z=lo+step*i,cost=evaluate(sign*z)
      if(cost<min){local=z;min=cost}
    }
    let l=Math.max(lo,local-step),r=Math.min(hi,local+step)
    for(let i=0;i<24;i++){
      const a=(2*l+r)/3,b=(l+2*r)/3
      if(evaluate(sign*a)<evaluate(sign*b))r=b
      else l=a
    }
  }
  assert(best,'Ambiguous weapon fit')
  return best.pose
}

// Re-measure from the encoded transform, not the requested angle. In particular,
// a safe floor distance does not make an unnecessary angle clamp acceptable.
function auditWeapon({shaft,grip,ground,pitch,margin,tolerance=.001}){
  const [tip,butt]=shaft
  const axis=diff(tip,butt),actual=bearing(axis)
  const angleError=Math.abs(Math.atan2(Math.sin((actual-pitch)*rad),Math.cos((actual-pitch)*rad))/rad)
  const clearance=ground-Math.max(tip[1],butt[1])
  const gripError=Math.abs(cross(diff(grip,butt),axis))/norm(axis)
  assert(angleError<=tolerance,'Weapon angle drift: '+angleError)
  assert(clearance>=margin-1e-4,'Weapon below floor margin: '+clearance)
  assert(gripError<=.001,'Weapon lost grip')
  return {actual,angleError,clearance,gripError}
}

// Adaptive piecewise linear keys. The caller measures forward-kinematic
// landmarks, not a norm of mixed position/angle parameters. Preserve cuts by
// anchoring both adjacent ticks. This only measures added compression error.
function reduceKeys(samples,anchors,errorAt,tolerance){
  const last=samples.length-1
  assert(last>0&&Number.isFinite(tolerance)&&tolerance>=0)
  const keep=new Set([0,last,...anchors])
  const sorted=()=>Array.from(keep).sort((a,b)=>a-b)
  const bounds=sorted()
  assert(bounds.every(i=>Number.isInteger(i)&&i>=0&&i<=last))
  const pending=bounds.slice(1).map((b,i)=>[bounds[i],b])
  while(pending.length){
    const [a,b]=pending.pop()
    let worst=tolerance,peak
    for(let t=a+1;t<b;t++){
      const prediction=interpolate(samples[a],samples[b],(t-a)/(b-a))
      const error=errorAt(prediction,t)
      assert(Number.isFinite(error)&&error>=0,'Invalid landmark residual')
      if(error>worst){peak=t;worst=error}
    }
    if(peak!==undefined){
      keep.add(peak)
      pending.push([a,peak],[peak,b])
    }
  }
  return sorted()
}
function interpolate(a,b,u){
  assert(a.length===b.length&&u>=0&&u<=1)
  return a.map((x,j)=>x+(b[j]-x)*u)
}
module.exports={solve2,bend,angles,fitWeapon,auditWeapon,reduceKeys,interpolate}
