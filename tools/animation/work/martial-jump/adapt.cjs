// The sketch and the production samples use the same 05_03 joint solution.
const assert=require('node:assert/strict')
const rig=require('../../../../assets/rigs/martial/rig.json')
const martialIdle=require('../../../../assets/rigs/martial_idle.json')
const arms=require('../../../rig/bo_study.json').rig_arms
const martialGuard=require('../../../rig/martial_guard.json').keys[0][1]

const plus=([x,y],[a,b])=>[x+a,y+b]
const sub=([x,y],[a,b])=>[x-a,y-b]
const mul=([x,y],s)=>[x*s,y*s]
const length=v=>Math.hypot(...v)
const unit=v=>mul(v,1/length(v))
const to=(a,b)=>unit(sub(b,a))
const distance=(a,b)=>length(sub(b,a))
const ray=(d,l=1)=>[l*Math.cos(d*Math.PI/180),l*Math.sin(d*Math.PI/180)]
const rotate=([x,y],d)=>plus(ray(d,x),ray(d+90,y))
const toward=(p,d,l)=>plus(p,mul(d,l))
const midpoint=(a,b)=>mul(plus(a,b),.5)
const part=n=>rig.parts.find(p=>p.node===n)
const legNodes=[[23,25,134],[27,29,135]]

function hinge(root,ankle,guide,a,b){
  const l=distance(root,ankle)
  assert(l>Math.abs(a-b)&&l<=a+b,'Foot contact outside leg reach')
  const u=to(root,ankle),h=(l*l+a*a-b*b)/(2*l)
  const v=rotate(u,90),k=toward(root,u,h),q=Math.sqrt(a*a-h*h)
  return [toward(k,v,q),toward(k,v,-q)].sort((p,r)=>distance(p,guide)-distance(r,guide))[0]
}
function adapt(frame, bind, idle=martialIdle){
  const buf=Buffer.from(idle.frames,'base64')
  const at=(n,x=0,y=0)=>[0,1].map(i=>{
    const m=j=>buf.readFloatLE((6*n+j+i)*4)
    return m(4)+x*m(0)+y*m(2)
  })
  // TrackJacket uses the lower-arm matrix at local x = 2.24.
  const guard=idle===martialIdle?martialGuard:
    [...Array(11),...at(10),...at(10,2.24),...at(19),...at(19,2.24)]
  const t=frame.target
  assert.equal(frame.facing,'front')
  assert(frame.right[0][0]<frame.left[0][0],'Source anatomical labels reversed')
  assert(Object.keys(t).every(k=>['guard','turn','nod','hip','arms','air','ground'].includes(k)),'Only rigid pose controls are allowed')
  const hip=t.hip||at(5)
  // The stock player has a planar chest. Rotate it as a unit. Compressing it
  // to simulate a depth turn also squashes the front of the approved gi.
  const body=p=>plus(hip,rotate(sub(p,at(5)),t.turn||0))
  const neck=midpoint(body(at(7)),body(at(16)))
  const head=plus(neck,rotate(sub(body(at(30,.44,-.55)),neck),t.nod||0))
  const pose={trunk:[head,neck,hip],nod:t.nod||0}
  for(const [i,side] of ['right','left'].entries()){
    const {upper,lower,sleeve,hand_part,guard_index,path}=arms[side]
    assert.deepEqual([upper,lower,sleeve,hand_part,guard_index],i?[16,19,20,45,1]:[7,10,14,46,0])
    assert.equal(rig.paths[upper],path)
    assert(part(hand_part).weights.flat().every(w=>w[0]===lower))
    const slot=11+guard_index*4
    const elbow0=guard.slice(slot,slot+2),palm0=guard.slice(slot+2,slot+4)
    const a=distance(at(upper),at(lower)), b=distance(elbow0,palm0)
    const sh=body(at(upper)), src=frame[side]
    let d1=to(src[0],src[1]), d2=to(src[1],src[2])
    if(t.arms?.[side]){
      assert(frame.hidden.some(k=>k.startsWith(side+'.')),'Only occluded arms allow a guide')
      const [angle1,angle2]=t.arms[side]
      d1=ray(angle1);d2=ray(angle2)
    }
    const e=t.guard?at(lower):toward(sh,d1,a)
    const hand=t.guard?palm0:toward(e,d2,b)
    pose[side]=[sh,e,hand]
    assert(Math.abs(distance(sh,e)-a)<.01&&Math.abs(distance(e,hand)-b)<.01)
    const [thigh,shin,foot]=legNodes[i],u=distance(at(thigh),at(shin)),v=distance(at(shin),at(foot))
    // Hips follow pelvis translation as in the 05_03 martial player.
    const root=plus(hip,sub(at(thigh),at(5)))
    let knee=at(shin),ankle=at(foot),toe=i?30:150
    if(t.air){
      const [p,q,d]=t.air[i]
      knee=plus(root,ray(p,u)); ankle=plus(knee,ray(q,v));toe=d
    } else if(t.ground){
      const [gx,gy,x,y,d]=t.ground[i]
      ankle=[x,y]; knee=hinge(root,ankle,[gx,gy],u,v);toe=d
    }
    const tip=plus(ankle,ray(toe,18.1))
    if(!t.air){
      tip[1]=0
      assert(knee[1]<0,'Knee below floor')
    }
    pose[i?'legL':'legR']=[root,knee,ankle,tip]
    assert(Math.abs(distance(root,knee)-u)<.01&&Math.abs(distance(knee,ankle)-v)<.01)
  }
  assert(pose.right[0][0]<pose.left[0][0])
  assert(Math.abs(distance(pose.left[0],pose.right[0])-distance(at(7),at(16)))<.01)
  if(['41,0','41,1','41,8','41,9'].includes(frame.id)){
    assert(pose.left[2][1]<pose.right[2][1] && pose.legL[1][1]<pose.legR[1][1])
  }
  if(['41,3','41,4','41,5','41,6'].includes(frame.id)){
    // Make the gap between the fist and knee legible at the drawing scale.
    assert(distance(pose.right[2],pose.legR[1])>13 && pose.right[2][1]<pose.legR[1][1], 'Right fist overlaps knee')
    assert(distance(pose.left[2],head)<51, 'Hidden arm moved away from cheek')
    assert(pose.legR[1][1]<pose.legL[1][1] && pose.legR[3][0]<pose.legL[3][0])
  }
  if(frame.id.startsWith('11,')){
    assert(pose.legR[1][1]>-17&&pose.legL[1][1]<-34)
    assert(distance(pose.left[2],pose.legL[1])<20,'Far hand must stay close to front knee')
  }
  if(bind) bind({body,pose,at,rig,idle,arms,guard})
  return pose
}
module.exports={adapt,midpoint,rotate,plus,sub,mul,ray,distance}
