const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {pt,rot,span}=require('../rig-preview/spartan-28.cjs')
const {soleReader}=require('../rig-preview/arm-audit.cjs')
const {bake,spacing,blade,checkHands}=require('./bake.cjs')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const idle=require('../../../../assets/rigs/spartan_idle.json')
const clip=require('../../../../assets/rigs/spartan_sunlight_arc.json')
const board=require('./pose-study.json')
const bytes=Buffer.from(clip.frames,'base64'),stride=24*rig.bones
const frame=t=>bytes.subarray(t*stride,(t+1)*stride)
const sub=([x,y],[u,v])=>[x-u,y-v]
const dist=(a,b)=>Math.hypot(...sub(a,b))
function checkArmDepth(order){
  assert(order.indexOf(7)<order.indexOf(9))
  for(const id of [8,14]){
    for(const far of [7,9,15])assert(order.indexOf(far)<order.indexOf(id),'Far elbow split across face')
    for(const near of [1,2,16])assert(order.indexOf(near)>order.indexOf(id),'Near arm behind helmet')
  }
  assert.equal(order.at(-1),16)
}
test('baked 217 samples and overlay are reproducible, start and end on the equipped idle',()=>{
  const solved=bake()
  assert(JSON.stringify(solved.clip)===JSON.stringify(clip))
  assert(JSON.stringify(solved.study)===JSON.stringify(board))
  assert.deepEqual([rig.rig,clip.rig,clip.fps,clip.seconds,clip.contact],['28_02_PF','28_02_PF',60,3.6,80])
  assert.equal(bytes.length,217*stride)
  for(const key of ['orders','hands','rear_hands','tips','sword_cels'])assert.equal(clip[key].length,217)
  for(const i of [0,216]){
    assert(frame(i).equals(Buffer.from(idle.frames,'base64').subarray(0,stride)))
    assert.deepEqual(clip.orders[i],idle.orders[0])
  }
  assert.equal(board.frames.length,217)
  for(const [i,s] of [[14,23],[22,24.5],[42,41.25],[43,64],[65,83],[71,85],[78,88.5],[80,88.75],[92,90.5]]){
    assert.equal(board.frames[i].sourceTime,s)
  }
  for(const row of board.frames){
    assert(row.rigSvg.startsWith('<svg')&&row.traceSvg.startsWith('<svg'))
    assert(row.traceSvg.includes(row.traceSource==='side'?'320 180':'1124 632'))
    assert(row.traceFile&&row.traceNote)
  }
})

test('all effect beats land on original frames in order, separate release and impact',()=>{
  const times=require('../../outputs/sunlight-arc/times.json')
  const expected=[23,36,38.5,76.8,85,88.5,88.75,89.5,90.5,91,91.5,92,94,100]
  assert.deepEqual(board.events.map(e=>e.time),expected)
  let previous=-1
  for (const {tick,time,label,note} of board.events){
    assert(tick>previous&&label&&note)
    assert.equal(board.frames[tick].sourceTime,time)
    assert(times[time]&&fs.existsSync(path.join(__dirname,'../../outputs/sunlight-arc/source',times[time])))
    previous=tick
  }
  for(let i=1;i<board.frames.length;i++)assert(board.frames[i].sourceTime>=board.frames[i-1].sourceTime)
  assert.equal(board.events.find(e=>e.label==='放出').tick,clip.contact)
  assert.equal(board.events.find(e=>e.label==='命中').tick,92)
})

test('the original right spear hand owns the crossguard and the left shield hand the rear grip',()=>{
  const right=[31,34,142],left=[25,28,141]
  checkHands({near:right,far:left})
  assert.throws(()=>checkHands({near:left,far:right}),/right spear hand/)
  assert.throws(()=>checkHands({near:right,far:[25,34,141]}),/left shield hand/)
  assert.deepEqual(clip.hands[0],pt(136))
  assert.deepEqual(clip.rear_hands[0],pt(143))
  for(const {tick,joints} of board.frames){
    assert.deepEqual(joints.near[2],clip.hands[tick])
    assert.deepEqual(joints.far[2],clip.rear_hands[tick])
  }
})

test('torso, shoulder and rigid limb links stay on their original bones; both soles are checked from alpha',()=>{
  const bottom=soleReader(rig,path.resolve(__dirname,'../../../../assets/rigs/spartan'),2)
  for(let t=0;t<=216;t++){
    const raw=frame(t),q=board.frames[t].joints
    for(let n=0;n<rig.bones;n++){
      const metric=buf=>{
        const [a,b,c,d]=[0,4,8,12].map(i=>buf.readFloatLE(n*24+i))
        return [a*a+b*b,c*c+d*d,a*c+b*d,a*d-b*c]
      }
      const a=metric(frame(0)),b=metric(raw)
      assert(a.every((x,i)=>Math.abs(x-b[i])<.002),'Changed bind basis F'+t+' node '+n)
    }
    const tilt=(rot(4,raw)-rot(4))*Math.PI/180
    for(const n of [25,31]){
      const [x,y]=sub(pt(n),pt(4))
      assert(dist(sub(pt(n,raw),pt(4,raw)),[x*Math.cos(tilt)-y*Math.sin(tilt),x*Math.sin(tilt)+y*Math.cos(tilt)])<.001)
    }
    for(const [name,u,v,w] of [['near',31,34,142],['far',25,28,141],['front',42,44,137],['rear',37,39,138]]){
      const limb=[u,v,w].map(n=>pt(n,raw))
      assert.deepEqual(q[name],limb)
      assert(Math.abs(dist(limb[0],limb[1])-span(u,v))<.001)
      assert(Math.abs(dist(limb[1],limb[2])-span(v,w))<.001)
      if(t)assert(dist(q[name][1],board.frames[t-1].joints[name][1])<18,'Elbow or knee pop at '+t)
    }
    for(const [slot,node] of [[3,137],[5,138]]){
      const movement=slot===5?Math.min(1,Math.max(0,(t-12)/16),Math.max(0,(198-t)/18)):0
      const floor=bottom(frame(0),slot,pt(node),16)-5*Math.sin(movement*Math.PI)
      assert(Math.abs(bottom(raw,slot,pt(node,raw),16)-floor)<=.5,'Skinned foot drift F'+t)
    }
  }
})

test('fixed blade and two on-axis grips, vertical charge, forward horizontal release and low finish',()=>{
  for(let t=0;t<=216;t++){
    assert.deepEqual(pt(142,frame(t)),clip.hands[t])
    assert.deepEqual(pt(141,frame(t)),clip.rear_hands[t])
    const a=clip.hands[t],b=clip.tips[t],c=clip.rear_hands[t]
    const axis=sub(b,a),handle=sub(c,a)
    assert(Math.abs(dist(a,b)-blade)<.001)
    assert.equal(clip.sword_cels[t],t>=14&&t<=198?'sword-strike':'idle')
    if(clip.sword_cels[t]==='idle')continue
    assert(Math.abs(dist(a,c)-spacing)<.001)
    assert(handle.every((v,j)=>Math.abs(v+spacing*axis[j]/blade)<.001),'Sliding hilt F'+t)
    assert(b[0]<230&&b[0]>-140&&b[1]>-320&&b[1]<-15,'Tip outside character stage F'+t)
    if(t>=42&&t<=65)assert(Math.abs(axis[0])<13&&axis[1]<-108)
    if(t===74)assert(axis[0]<-90&&axis[1]<-45)
    if(t===80)assert(dist(a,[114.17,-126])<1&&axis[0]>110&&Math.abs(axis[1])<.001)
    if(t>=87&&t<=144)assert(axis[1]>38&&a[1]>-80)
  }
})

test('sword replaces both idle weapons; restore the spear and shield only at the idle edge',()=>{
  assert(!('shield_inner' in clip)&&!('shield_part' in clip))
  for(let t=0;t<=216;t++){
    const order=clip.orders[t],q=board.frames[t].joints
    const equipped=t<=3||t>=212
    assert.equal(order.includes(10),equipped,'Spear at F'+t)
    assert.equal(order.includes(17),equipped,'Shield at F'+t)
    assert.equal(!!q.shield,equipped)
    assert.equal(!!q.spear,equipped)
    if(equipped){
      assert.deepEqual(pt(136,frame(t)),q.near[2])
      assert.deepEqual(pt(143,frame(t)),q.far[2])
    }
  }
})

test('whole far arm behind helmet, only original palm triangles over handle',()=>{
  const source=fs.readFileSync(path.resolve(__dirname,'../../../../games/xubodang/classic/battle/sunlight_sword.gd'),'utf8')
  const faces=JSON.parse(source.match(/PALM_FACES := (\[.*?\])/)[1])
  for(let t=14;t<=198;t++){
    const order=clip.orders[t]
    assert.deepEqual([...order].sort((a,b)=>a-b),idle.orders[0].filter(i=>i!==10&&i!==17).sort((a,b)=>a-b))
    checkArmDepth(order)
    for(const [slot,wrist] of [[2,142],[9,141]]){
      const raw=frame(t),part=rig.parts[slot]
      const vertices=part.weights.map(row=>[0,1].map(j=>row.reduce((sum,[n,x,y,w])=>{
        const f=k=>raw.readFloatLE(n*24+(j+k)*4)
        return sum+w*(x*f(0)+y*f(2)+f(4))
      },0)))
      const own=[]
      for(let j=0;j<part.indices.length;j+=3){
        const tri=part.indices.slice(j,j+3)
        if(tri.every(i=>dist(vertices[i],pt(wrist,raw))<=6.1))own.push(...tri)
      }
      assert.deepEqual(own,faces)
    }
  }
  assert.throws(()=>checkArmDepth([17,6,5,12,0,3,11,4,13,7,8,14,9,15,1,2,16]),/elbow split/)
})
