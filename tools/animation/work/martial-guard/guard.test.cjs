// Run from the project root with node --test tools/animation/work/martial-guard/guard.test.cjs
const {test}=require('node:test')
const assert=require('node:assert/strict')
const {solve,study,forearmRadius}=require('./build.cjs')
const {sourcePose}=require('./trace.cjs')
const {plus,sub,distance,rotate}=require('../martial-jump/adapt.cjs')
const rig=require('../../../../assets/rigs/martial/rig.json')
const idle=require('../../../../assets/rigs/martial_idle.json')
const clip=require('../../../../assets/rigs/martial_guard.json')
const board=require('./pose-study.json')
const {validateMotion}=require('../rig-preview/preview.cjs')
const raw=Buffer.from(clip.frames,'base64'),stride=rig.bones*24
const sample=t=>raw.subarray(t*stride,(t+1)*stride)
const motion={frames:clip.frames,orders:clip.orders,seconds:clip.seconds,loop:clip.loop}
const near=(a,b,label)=>assert(distance(a,b)<.001,label+' '+a+' ≉ '+b)
function at(t,n,x=0,y=0){
  return [0,1].map(i=>{
    const f=j=>raw.readFloatLE(t*stride+n*24+4*(j+i))
    return f(4)+x*f(0)+y*f(2)
  })
}
function skin(t,slot){
  return rig.parts[slot].weights.map(row=>row.reduce((p,[n,x,y,w])=>
    plus(p,at(t,n,x,y).map(v=>v*w)),[0,0]))
}

test('one native 05_03 pose track, no new rig or skin, exact idle seams',()=>{
  validateMotion(motion)
  assert.deepEqual([clip.rig,clip.outfit,clip.fps,clip.orders.length,clip.loop],
    ['05_03_PF','martial',60,61,false])
  assert.deepEqual([clip.guard,clip.contact,clip.recoil,clip.stable,clip.release],[12,30,34,42,48])
  for(const key of ['parts','height','cloth_weights','textures','bind','scale'])assert(!(key in clip))
  for(const side of ['7','12']){
    for(const t of [0,60])assert.deepEqual(clip.cloth_delta[side][t],idle.cloth_delta[side][0])
  }
  for(const t of [0,60])assert(sample(t).equals(Buffer.from(idle.frames,'base64').subarray(0,stride)))
  const solved=solve()
  assert.deepEqual(motion,solved.motion)
  assert(JSON.stringify(board)===JSON.stringify(study(solved)))
})

test('torso drives both shoulders; track anatomical arms through sleeve, elbow and palm',()=>{
  const base=board.frames[0].joints
  for(const {tick:t,joints:p} of board.frames){
    near(at(t,5),p.trunk[2],'pelvis')
    near(at(t,30,.44,-.55),p.trunk[0],'head')
    assert(p.left[0][0]>p.right[0][0]&&p.facing==='front')
    for(const [name,upper,lower,sleeve,hand] of [['right',7,10,14,11],['left',16,19,20,6]]){
      const [s,e,w]=p[name]
      near(plus(p.trunk[2],rotate(sub(at(0,upper),at(0,5)),p.turn)),s,'shoulder follows torso')
      near(at(t,upper),s,'shoulder')
      near(at(t,lower),e,'elbow')
      // The original wrist calibrations are offset from the bone axes.
      const axis=sub(at(t,lower,1),e),start=sub(at(0,lower,1),at(0,lower))
      const deg=v=>Math.atan2(v[1],v[0])*180/Math.PI
      near(plus(e,rotate(sub(base[name][2],base[name][1]),deg(axis)-deg(start))),w,'palm')
      assert(rig.parts[hand].weights.flat().every(a=>a[0]===lower))
      const sleeveSlot=rig.parts.findIndex(part=>part.node===sleeve)
      assert(clip.orders[t].includes(sleeveSlot))
      for(let i=0;i<2;i++)assert(Math.abs(distance(p[name][i],p[name][i+1])-
        distance(base[name][i],base[name][i+1]))<.001)
    }
  }
})

test('planted ankles and skinned sole vertices remain on the equipped idle line',()=>{
  for(const [chain,a,b,c,slot] of [['legR',23,25,134,5],['legL',27,29,135,4]]){
    const sole=points=>points.reduce((u,v)=>u[1]<v[1]?v:u)
    const floor=sole(skin(0,slot))
    for(const {tick:t,joints:p} of board.frames){
      for(const [i,bone] of [a,b,c].entries())near(at(t,bone),p[chain][i],chain)
      near(at(t,c),at(0,c),'ankle drift')
      near(sole(skin(t,slot)),floor,'sole drift')
    }
  }
})

function checkDepth(order,t){
  const head=board.frames[t].joints.trunk[0]
  if(skin(t,6).some(v=>distance(v,head)<40)){
    assert(order.indexOf(6)>order.indexOf(9),'Forearm behind head')
  }
}
test('wrist covers the temple, other fist stays at waist, no layer swap on overlap',()=>{
  for(const {tick:t,joints:p} of board.frames){
    checkDepth(clip.orders[t],t)
    if(t<12||t>48)continue
    const [head,,hip]=p.trunk
    assert(p.left[2][0]>head[0]&&p.left[2][0]<p.left[1][0])
    assert(Math.abs(p.left[2][1]-head[1])<8)
    const [,elbow,fist]=p.right
    assert(fist[0]>elbow[0]+22&&fist[0]<hip[0],'The rear fist must turn back inward')
    assert(hip[0]-fist[0]<31&&fist[1]-hip[1]<-26,'Keep the fist at belt height')
    assert(p.legR[1][1]-p.right[2][1]>25)
    if(t<=30||t>=42)assert(sample(t).equals(sample(12)))
  }
  assert.throws(()=>checkDepth(idle.orders[0],12),/Forearm behind head/)
  assert(!sample(34).equals(sample(30)))
})

test('bare-arm contact follows the equipped forearm in both guards, including recoil',()=>{
  const radius=forearmRadius()
  assert(Math.abs(radius-5.28)<.07,'Unexpected equipped forearm half-width')
  for(const [track,rows,low] of [[clip,board.frames,false],[clip.low_guard,board.lowFrames,true]]){
    assert(!Object.keys(track).some(k=>/shield|ward|weapon/.test(k)))
    const {frames,orders,seconds,loop}=track
    validateMotion({frames,orders,seconds,loop})
    assert.equal(track.guard_segments.length,61)
    const bytes=Buffer.from(frames,'base64')
    for(const {tick:t,joints:p} of rows){
      const segment=track.guard_segments[t]
      const start=t*stride+19*24
      const elbow=[bytes.readFloatLE(start+16),bytes.readFloatLE(start+20)]
      near(segment.slice(0,2),elbow,'segment starts at elbow')
      near(segment.slice(2,4),p.left[2],'segment ends at palm')
      const leftArmAxis=[bytes.readFloatLE(start),bytes.readFloatLE(start+4)]
      const neutralAxis=sub(at(0,19,1),at(0,19))
      const angle=([x,y])=>Math.atan2(y,x)*180/Math.PI
      const rest=board.frames[0].joints.left
      near(plus(elbow,rotate(sub(rest[2],rest[1]),angle(leftArmAxis)-angle(neutralAxis))),p.left[2],'baked palm')
      assert.equal(segment[4],radius)
      if(t>=12&&t<=48){
        const targets=low?[-137.14,-110.8]:[-182.26]
        for(const y of targets){
          assert(y>=Math.min(segment[1],segment[3])-radius&&y<=Math.max(segment[1],segment[3])+radius,'Unreachable attack Y='+y+' F'+t)
        }
      }
      if(!low)continue
      assert.deepEqual(p.left[0],board.frames[t].joints.left[0])
      for(const chain of ['trunk','right','legR','legL'])assert.deepEqual(p[chain],board.frames[t].joints[chain])
      for(let n=0;n<rig.bones;n++){
        if([16,17,18,19,20].includes(n))continue
        const i=t*stride+n*24
        assert(bytes.subarray(i,i+24).equals(raw.subarray(i,i+24)),'Low guard moved an unrelated bone')
      }
    }
  }
})

test('native tracing uses capture timestamps, leaves hidden frames untraced and declares interpolation',()=>{
  const src=board.sourceTraces
  assert.deepEqual([Object.keys(src.eaT8RJ).length,Object.keys(src.j8Mqkb).length],[60,68])
  assert.equal(board.frames[30].source.timeMs,890)
  assert.deepEqual(board.frames[30].trace.left,[])
  assert.equal(board.frames[34].designed,true)
  for(const id of [29,30,31])assert(!src.j8Mqkb[id+'.jpg'].traceSvg.includes('<path'))
  for(const rows of Object.values(src)){
    const ordered=Object.values(rows)
    assert(ordered.every((v,i)=>!i||v.timeMs>ordered[i-1].timeMs))
    for(const {trace,actorBox:[x,y,w,h]} of ordered){
      for(const id of ['trunk','left','right','legL','legR']){
        for(const [a,b] of trace[id])assert(a>x&&a<x+w&&b>y&&b<y+h)
      }
    }
  }
  // Camera/knockback variation belongs to the raw traces alone.
  const a=sourcePose('eaT8RJ',20).trace,b=sourcePose('j8Mqkb',20).trace
  assert.notDeepEqual(a.trunk,b.trunk)
  for(const arm of ['right','left']){
    for(let i=0;i<3;i++)near(sub(a[arm][i],a.trunk[2]),sub(b[arm][i],b.trunk[2]),'registration')
  }
})
