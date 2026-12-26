// Source pixels and rig space both use +Y down. The caller explicitly chooses
// whether to mirror X *after* assigning the physical limb. Angles are absolute
// segment directions in degrees, never parent-relative rotations.
const assert=require('node:assert/strict')
const point=p=>Array.isArray(p)&&p.length===2&&p.every(Number.isFinite)

function directions(points,{mirrorX,step=0}){
  assert.equal(typeof mirrorX,'boolean','Specify source-to-rig facing')
  assert(points.length>1&&points.every(point),'Invalid source landmarks')
  assert(Number.isFinite(step)&&step>=0,'Invalid angle step')
  return points.slice(1).map(([x,y],i)=>{
    const [a,b]=points[i],dx=x-a,dy=y-b
    assert(dx||dy,'Coincident landmarks require a marked estimate')
    const angle=Math.atan2(dy,mirrorX?-dx:dx)*180/Math.PI
    return step?Math.round(angle/step)*step:angle
  })
}

// Only used to migrate an already approved drawing. A new pose needs no
// target array. Store residuals in the action file, never back in the trace.
function corrections(source,approved,options){
  const from=directions(source,options)
  const to=directions(approved,{...options,mirrorX:false})
  assert.equal(from.length,to.length,'Different chain lengths')
  const delta=to.map((v,i)=>(v-from[i]+540)%360-180)
  while(delta.at(-1)===0)delta.pop()
  return delta
}

function mapChain(source,root,lengths,{mirrorX,step,delta=[]}){
  const angles=directions(source,{mirrorX,step})
  assert(point(root)&&lengths.length===angles.length&&lengths.every(n=>Number.isFinite(n)&&n>0),
    'Provide one positive native length per segment and an attached root')
  assert(delta.length<=angles.length&&delta.every(Number.isFinite),'Invalid angle corrections')
  const out=[[...root]]
  for(const [i,degrees] of angles.entries()){
    const a=(degrees+(delta[i]??0))*Math.PI/180
    const [x,y]=out[i]
    out.push([x+Math.cos(a)*lengths[i],y+Math.sin(a)*lengths[i]])
  }
  return out
}
module.exports={mapChain,corrections}
