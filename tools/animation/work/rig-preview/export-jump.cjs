// node tools/animation/work/rig-preview/export-jump.cjs [--check]
// Compile original rig transforms only. Never deploy the review board, its
// raster samples, or the two guard calibration frames around Spartan's motion.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {execFileSync}=require('node:child_process')
const {equipped}=require('./preview.cjs')
const {pt,rot,span,angle,ends}=require('./spartan-28.cjs')
const {solve2}=require('./motion-fit.cjs')
const assets=path.resolve(__dirname,'../../../../assets/rigs')

// In 28_02 the palm is part of the forearm. Keep only the four existing
// terminal faces that cross the shaft, just as in palm_capture.gd. Resolve
// them once at bake time and reject a changed mesh or a slipping grip.
function singleGrip(rig,frames,count){
  const slot=node=>rig.parts.findIndex(p=>p.node===node)
  const forearm=slot(53),pole=slot(136)
  const part=rig.parts[forearm]
  let faces
  for(let i=0;i<count;i++){
    const f=(bone,n)=>frames.readFloatLE(((i*rig.bones+bone)*6+n)*4)
    const inside=part.weights.map(weights=>{
      const xy=[0,1].map(j=>weights.reduce((v,[bone,x,y,w])=>
        v+w*(f(bone,j)*x+f(bone,j+2)*y+f(bone,j+4)),0)-f(142,j+4))
      return Math.hypot(...xy)<=6.1
    })
    const indices=[]
    for(let j=0;j<part.indices.length;j+=3){
      const face=part.indices.slice(j,j+3)
      if(face.every(k=>inside[k]))indices.push(...face)
    }
    assert.equal(indices.length,12,'Unexpected grip at F'+(20+i))
    if(faces)assert.deepEqual(indices,faces,'Fist drifts relative to grip at F'+(20+i))
    else faces=indices
  }
  return {forearm,pole,faces}
}

// The guard carries the shield in hand, F020–103 carries it on the back.
// Preserve every original jump frame; the two short transfers are separate.
function transfers(rig,raw,order,bake){
  const idle=require(path.join(assets,'spartan_idle.json'))
  const stride=24*rig.bones
  const frames=[],orders=[],inner=[]
  const rad=Math.PI/180
  const add=([x,y],[u,v])=>[x+u,y+v],sub=([x,y],[u,v])=>[x-u,y-v]
  const ray=(d,r)=>[Math.cos(d*rad)*r,Math.sin(d*rad)*r]
  const rotate=([x,y],a)=>add(ray(a,x),ray(a+90,y))
  const delta=(a,b)=>(b-a+540)%360-180
  const bottom=require('./arm-audit.cjs').soleReader(rig,path.join(assets,'spartan'),2)
  const duration=10
  function bridge(edge,x){
    const t=x*x*(3-2*x),wave=Math.sin(t*Math.PI)
    const mix=(a,b)=>a+t*(b-a)
    const blend=(a,b)=>a.map((v,i)=>mix(v,b[i]))
    const rotation=id=>delta(rot(id),rot(id,edge))*t
    const hip=blend(pt(4),pt(4,edge)),lean=rotation(4)
    const attach=id=>add(hip,rotate(sub(pt(id),pt(4)),lean))
    const headTurn=rotation(140)
    const head=add(attach(5),rotate(sub(pt(140),pt(5)),headTurn))
    const chain=(u,v,w)=>{
      const upper=attach(u)
      const lower=add(upper,rotate(sub(pt(v),pt(u)),rotation(u)))
      return [upper,lower,add(lower,rotate(sub(pt(w),pt(v)),rotation(v)))]
    }
    const near=chain(31,34,142),far=chain(25,28,141)
    const pitch=rot(136)+rotation(136)
    const slide=Math.hypot(...sub(pt(136,edge),pt(142,edge)))
    const spear=ends.map(d=>add(near[2],ray(pitch,d-slide*t)))
    assert(spear.every(q=>q[1]<-5))
    // Transfer at the side of the chest, not across the face. The wrist
    // carries the shield while it turns, then slides off the leading rim.
    const back=t>=.23
    const xfer=Math.max(0,(t-.2)/.8)
    const pull=xfer*xfer*(3-2*xfer)
    const shield=far[2].map((v,i)=>v+(pt(143,edge)[i]-v)*pull)
    const hand=blend(far[2],shield).map((v,i)=>v+(far[2][i]-v)*pull)
    far.splice(0,3,...solve2(far[0],[span(25,28),span(28,141)],hand,1))
    const pose={trunk:[head,null,hip],headTurn,near,far,pitch,spear,shield}
    // Guard and jump bend the rear knee in opposite projected directions.
    // Let it extend through straight during a low step without stretching it.
    const setLeg=(name,u,v,w,y)=>{
      const root=add(hip,sub(pt(u),pt(4)))
      const a=span(u,v),b=span(v,w)
      if(name==='front'){
        pose[name]=solve2(root,[a,b],[mix(pt(w)[0],pt(w,edge)[0]),y],-1)
        return
      }
      const bend=buf=>delta(angle(sub(pt(v,buf),pt(u,buf))),angle(sub(pt(w,buf),pt(v,buf))))
      const k=mix(bend(),bend(edge))
      const offset=add([a,0],ray(k,b))
      const d=Math.hypot(...offset),dy=y-root[1]
      assert(d>=Math.abs(dy))
      const dx=-Math.sqrt(d*d-dy*dy)
      pose[name]=[root,add(root,ray(angle([dx,dy])-angle(offset),a)),add(root,[dx,dy])]
    }
    const feet=[['front',42,44,137,3],['rear',37,39,138,5]]
    for(const [name,u,v,w] of feet)setLeg(name,u,v,w,mix(pt(w)[1],pt(w,edge)[1]))
    for(const [name,u,v,w,slot] of feet){
      const floor=-5*(1-t)-(name==='rear'?wave*8:0)
      for(let n=0;n<6;n++){
        const ankle=pose[name][2]
        const diff=bottom(bake(pose),slot,ankle,16)-floor
        if(Math.abs(diff)<=.65)break
        setLeg(name,u,v,w,ankle[1]-diff)
      }
      assert(Math.abs(bottom(bake(pose),slot,pose[name][2],16)-floor)<=1)
    }
    const frame=bake(pose)
    if(!back){
      assert(Math.hypot(...sub(pt(143,frame),pt(141,frame)))<.001,'Detached guard shield')
      assert(Math.hypot(...sub(pt(143,frame),pt(140,frame)))>60,'Front shield hides head')
    }
    for(const [u,v,w] of [[31,34,142],[25,28,141],[42,44,137],[37,39,138]]){
      for(const [a,b] of [[u,v],[v,w]]){
        assert(Math.abs(Math.hypot(...sub(pt(a,frame),pt(b,frame)))-span(a,b))<.001,'Changed limb length')
      }
    }
    const grip=sub(pt(142,frame),pt(136,frame))
    assert(Math.hypot(...sub(grip,ray(rot(136,frame),slide*t)))<.001,'Palm lost shaft')
    frames.push(frame)
    orders.push(back?order:idle.orders[0])
    inner.push(back)
  }
  for(let i=1;i<=duration;i++)bridge(raw.subarray(0,stride),i/(duration+1))
  for(let i=duration;i>=1;i--)bridge(raw.subarray(-stride),i/(duration+1))
  return {frames:Buffer.concat(frames).toString('base64'),orders,shield_inner:inner,shield_part:idle.shield_part}
}

function compile(outfit,source){
  const {motion}=source
  const {height,lift,landing}=source.study
  const spartan=outfit==='spartan'
  const rig=require(path.join(assets,spartan?'spartan':'martial','rig.json'))
  equipped(outfit).validateMotion(motion)
  const fps=spartan?60000/1001:60
  const count=height.length
  const start=spartan?1:0
  const stride=24*rig.bones
  assert.equal(motion.orders.length,count+start*2)
  assert(height.every(n=>Number.isFinite(n)&&n>=0))
  assert(lift>0&&lift<landing&&landing<count)
  assert(height.slice(0,lift).every(h=>!h)&&height.slice(landing).every(h=>!h))
  assert(height.slice(lift+1,landing).every(h=>h>0))
  const raw=Buffer.from(motion.frames,'base64').subarray(start*stride,(start+count)*stride)
  const track={frames:raw.toString('base64'),orders:motion.orders.slice(start,start+count),seconds:count/fps,loop:false}
  const clip=JSON.parse(execFileSync('python',['-B','-X','utf8',path.join(__dirname,'sample.py'),'--prepare',outfit],
    {input:JSON.stringify(track),maxBuffer:16*1024*1024,encoding:'utf8'}))
  if(spartan){
    assert(clip.shield_inner.every(Boolean))
    clip.grip=singleGrip(rig,raw,count)
    assert(clip.orders.every(order=>order.at(-1)===clip.grip.pole))
    clip.transitions=transfers(rig,raw,clip.orders[0],source.bake)
  }
  if(outfit==='martial'){
    // Bind the actual equipped guard's sleeves in DuelBody, never fork weights.
    delete clip.cloth_weights
    clip.folded_frames=clip.folded_gi
    delete clip.folded_gi
  }
  const transfer=spartan?clip.transitions.orders.length/2:0
  // Use reference positions only to locate events, never for arena travel.
  const rise=height.findIndex(h=>h>0),peak=height.indexOf(Math.max(...height))
  assert(lift<=rise&&rise<peak&&peak<landing-1)
  return {...clip,outfit,rig:rig.rig,fps,lift,rise,peak,landing,intro:transfer,outro:transfer}
}

function exportJumps(check){
  const martial=require('../martial-jump/trajectory.cjs')
  const sources={
    martial:{motion:martial.motion,study:{height:martial.height,lift:martial.height.findIndex(h=>h>0),landing:martial.touch}},
    ninja:require('../ninja-jump/build.cjs'),
    spartan:require('../spartan-jump/perform.cjs')
  }
  for(const [name,source] of Object.entries(sources)){
    const clip=compile(name,source)
    const file=path.join(assets,name+'_jump.json')
    const output=JSON.stringify(clip)+'\n'
    if(check)assert(fs.readFileSync(file,'utf8').replaceAll('\r\n','\n')===output,'Regenerate '+file)
    else fs.writeFileSync(file,output)
    console.log(name,clip.rig,clip.orders.length,'ticks, lift',clip.lift,'peak',clip.peak,'land',clip.landing)
  }
}
if(require.main===module)exportJumps(process.argv.includes('--check'))
