// The mesh only bounds the integration domain. Its edges never emit light.
export const releaseX=-1.21
// Combat ticks since contact. The blast column and the horizontal feed
// share the same decay, independent of the selected presentation clock.
export const blastEnd=62
function ramp(a,b,x){
  const u=Math.max(0,Math.min(1,(x-a)/(b-a)))
  return u*u*(3-2*u)
}
export function supply(age){
  return (1-.43*ramp(16,23,age))*(1-ramp(43,blastEnd,age))
}
export function buildBeam({target},progress,width,age,launch=false){
  const end=Math.min(7,releaseX+(target[0]-releaseX)*progress)
  // The lens can retreat, but the sustained axis and source stay in world space.
  const start=launch?releaseX+.68*progress:releaseX
  const power=width*(1-.41*ramp(16,23,age)-.29*ramp(43,blastEnd,age))*Math.min(1,progress*1.65)
  const height=.67
  const r=1.6*power
  const position=[]
  for(const z of [-r,r])for(const y of [height-r,height+r])for(const x of [start-.12,end+.12])position.push(x,y,z)
  const index=[0,2,1,1,2,3,4,5,6,6,5,7,0,4,2,2,4,6,1,3,5,5,3,7,0,1,4,4,1,5,2,6,3,3,6,7]
  return {position,index,axis:[1,0,0],start,end,power,height}
}
export function groundSegment({vp},shape){
  const project=x=>{
    const w=vp[3]*x+vp[15]
    return [640*(1+(vp[0]*x+vp[12])/w),360*(1-(vp[1]*x+vp[13])/w)]
  }
  return [...project(shape.start),...project(shape.end)]
}
