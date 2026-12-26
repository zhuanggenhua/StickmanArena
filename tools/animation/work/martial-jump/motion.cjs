// 001 drives the existing rig in model space like martial_run and martial_bo.
// No meshes, texture handles, clothing weights or garment overrides here.
const assert=require('node:assert/strict')
const {adapt,rotate,sub,plus,distance}=require('./adapt.cjs')
const angle=([x,y])=>Math.atan2(y,x)*180/Math.PI
const turn=(a,b,c,d)=>angle(sub(d,c))-angle(sub(b,a))
function key(frame,baseline){
  let result
  adapt(frame,({pose,at,rig,idle,arms,guard})=>{
    const order=idle.orders[0].slice()
    const raw=Buffer.from(idle.frames,'base64').subarray(0,rig.bones*24)
    result={raw,order}
    if(frame.target.guard)return
    const move=(pivot,dest,degrees,...nodes)=>{
      const map=p=>plus(dest,rotate(sub(p,pivot),degrees))
      for(const node of nodes){
        const m=map(at(node))
        const values=[...sub(map(at(node,1)),m),...sub(map(at(node,0,1)),m),...m]
        values.forEach((x,j)=>raw.writeFloatLE(x,node*24+j*4))
      }
      return map
    }
    const chest=move(at(5),pose.trunk[2],frame.target.turn,5,6,15,36,37,38)
    move(at(30,.44,-.55),pose.trunk[0],frame.target.turn+pose.nod,30)
    for(const [side,arm] of Object.entries(arms)){
      const {upper,lower,sleeve,guard_index}=arm
      const [s,e,p]=pose[side]
      const j=13+4*guard_index,rest=guard.slice(j,j+2)
      assert(distance(chest(at(upper)),s)<.001,'Detached shoulder '+side)
      const above=move(at(upper),s,turn(at(upper),at(lower),s,e),upper,sleeve)
      const below=move(at(lower),e,turn(at(lower),rest,e,p),lower-2,lower-1,lower)
      assert(distance(above(at(lower)),e)<.001&&distance(below(rest),p)<.001,'Broken arm '+side)
    }
    for(const [side,a,b,c] of [['legR',23,25,134],['legL',27,29,135]]){
      const [hip,knee,ankle,toe]=pose[side]
      move(at(a),hip,turn(at(a),at(b),hip,knee),a)
      move(at(b),knee,turn(at(b),at(c),knee,ankle),b-1,b)
      const footAngle=frame.target.air?angle(sub(toe,ankle))-(a===23?150:30):
        frame.id.startsWith('11,')&&a===23?-30:0
      move(at(c),ankle,footAngle,c)
    }
    const reorder=(id,atEnd)=>{
      order.splice(order.indexOf(id),1)
      if(atEnd)order.push(id)
      else order.unshift(id)
    }
    if(['41,0','41,1','41,8','41,9'].includes(frame.id)){
      for(const slot of [0,7,6])reorder(slot,true)
    }else if(frame.id.startsWith('11,')){
      reorder(6,false)
      reorder(11,true)
    }
  },baseline)
  return result
}
module.exports=function motion(frames,shots,baseline){
  const poses=frames.map(frame=>key(frame,baseline))
  const samples=shots.flatMap(row=>Array(row.ticks).fill(poses[row.index]))
  return {frames:Buffer.concat(samples.map(s=>s.raw)).toString('base64'),
    orders:samples.map(s=>s.order),loop:false,seconds:samples.length/60}
}
