const {test}=require('node:test')
const assert=require('node:assert/strict')
const {sheet,check}=require('./build.cjs')
const {measure,heading,hiddenShaft}=require('../../rig-preview/contact-study.cjs')
const {pt,span,rot}=require('../../rig-preview/spartan-28.cjs')
const {blocks,adjustments}=require('./poses.cjs')
const {length,project}=require('./project.cjs')
const {corrections}=require('../../rig-preview/retarget.cjs')
const row=f=>sheet[f-20]
const sub=([x,y],[u,v])=>[x-u,y-v]
const dist=(a,b)=>Math.hypot(...sub(a,b))
const close=(a,b)=>assert(Math.abs(a-b)<1e-6,a+' != '+b)
const run=Buffer.from(require('../../../../../assets/rigs/spartan_run.json').frames,'base64')

test('84 consecutive original exposures with measured translations, no interpolated drawings',()=>{
  assert.equal(sheet.length,84)
  assert.equal(blocks.length,40)
  assert.deepEqual(blocks.map(b=>b[0]),sheet.flatMap(({src:s})=>s.id===s.key?[s.id]:[]))
  assert.equal(row(48).src.key,47)
  assert.equal(row(72).src.key,65)
  assert.equal(row(83).src.key,82)
  for(const [i,{src,now}] of sheet.entries()){
    assert.equal(src.id,20+i)
    assert.equal(src.key,now.key)
    const first=row(src.key)
    for(const key of ['near','far','front','rear','spear','trunk']){
      src[key].forEach((point,j)=>{
        const compare=(s,p)=>sub(p,s.trunk[2])
        close(dist(compare(src,point),compare(first.src,first.src[key][j])),0)
        close(dist(now[key][j],first.now[key][j]),0)
      })
    }
    assert(src.spear[0][0]<src.spear[1][0]&&now.spear[0][0]>now.spear[1][0])
  }
})
test('all arm and airborne leg adjustments reproduce the reviewed sheet, without a second pose input',()=>{
  const file=require('node:fs').readFileSync(require.resolve('./sheet.js'),'utf8').trim()
  const approved=JSON.parse(file.slice('window.POSE_BOARD='.length,-1))
  const changes={near:{},far:{},front:{},rear:{}}
  for(const [i,{src,now}] of sheet.entries()){
    for(const name of Object.keys(changes)){
      const target=approved[i].now[name]
      now[name].forEach((p,j)=>assert(dist(p,target[j])<.00001))
      if(src.key!==src.id||(!now.air&&(name==='front'||name==='rear')))continue
      const delta=corrections(src[name],target,{mirrorX:true,step:1})
      if(delta.length)changes[name][src.key]=delta
    }
  }
  assert.deepEqual(adjustments,changes)
  // Turning the observed forearm moves the approved hand and spear together.
  const {src,now}=row(48),turn=structuredClone(src)
  turn.near[2][1]+=4
  const changed=project(turn)
  assert(dist(changed.near[2],now.near[2])>1)
  close(dist(sub(changed.spear[0],now.spear[0]),sub(changed.near[2],now.near[2])),0)
  assert.deepEqual(changed.far,now.far)
})
test('both shoulders stay on one chest, head centre follows its pivot, shield stays on the run socket',()=>{
  const turn=([x,y],deg)=>{
    const r=deg*Math.PI/180
    return [x*Math.cos(r)-y*Math.sin(r),x*Math.sin(r)+y*Math.cos(r)]
  }
  for(const {now:p} of sheet){
    const lean=blocks.find(b=>b[0]===p.key)[2]
    const relative=point=>sub(point,p.trunk[2])
    for(const [chain,id] of [[p.near,31],[p.far,25]]){
      close(dist(relative(chain[0]),turn(sub(pt(id),pt(4)),lean)),0)
    }
    const pivot=turn(sub(pt(5),pt(4)),lean)
    close(dist(sub(relative(p.trunk[0]),pivot),turn(sub(pt(140),pt(5)),lean*.31)),0)
    const offset=turn(sub(pt(143,run),pt(4,run)),lean+rot(4)-rot(4,run))
    close(dist(relative(p.shield),offset),0)
    close(dist(...p.spear),length)
  }
  assert(row(98).old.shieldOnBack&&!row(99).old.shieldOnBack)
  assert(sheet.every(r=>r.now.shieldOnBack))
})
test('F048 catches the offending arm on top and the opposite error of burying the fist',()=>{
  const {src,now,prior}=row(48)
  assert(prior.hidden>70)
  assert.equal(hiddenShaft(now),0)
  const swapped=(a,b)=>now.layers.map(k=>k===a?b:k===b?a:k)
  assert.throws(()=>check(src,{...now,layers:swapped('near','shaft')}),/Shaft behind limb/)
  assert.throws(()=>check(src,{...now,layers:swapped('fist','shaft')}),/Fist behind pole/)
  assert.throws(()=>check(src,{...now,layers:swapped('far','near')}),/draw order/)
  const bad=structuredClone(now)
  bad.far[2]=now.near[2]
  assert.throws(()=>check(src,bad),/False second grip/)
  for(const [dx,dy] of [[0,10],sub(...now.spear).map(x=>x*.08)]){
    const shifted=now.spear.map(([x,y])=>[x+dx,y+dy])
    assert.throws(()=>check(src,{...now,spear:shifted}),/Wrong grip/)
  }
})
test('overhead clearance uses the solid helmet and excludes the separate plume',()=>{
  for(const f of [59,62,65,76,80]){
    const {src,now,metrics,prior}=row(f)
    assert(prior.crownGap<0&&metrics.crownGap>2.5)
    const p=structuredClone(now)
    p.trunk[0][1]-=10
    assert.throws(()=>check(src,p),/solid helmet/)
  }
})
test('a rigidly rotated arm preserves reach and bend but fails the source directions',()=>{
  for(const f of [86,88]){
    const {src,now,metrics,prior}=row(f)
    assert(prior.headingError.every(v=>v>50))
    assert(metrics.headingError.every(v=>v<4))
    const p=structuredClone(now)
    const [x,y]=p.near[0]
    p.near=p.near.map(([a,b])=>[x+b-y,y-a+x])
    const [u,v]=sub(p.near[2],now.near[2])
    p.spear=p.spear.map(([a,b])=>[a+u,b+v])
    const m=measure(src,p)
    close(m.reachError,metrics.reachError)
    close(m.bendError,metrics.bendError)
    assert.throws(()=>check(src,p),/rotated away/)
  }
})
test('stationary toe contacts, positive knee bend, aerial separation and landing depth',()=>{
  const {solve2}=require('../../rig-preview/motion-fit.cjs')
  for(const {src,now:p} of sheet){
    if(p.air){
      assert(p.front[1][0]-p.rear[1][0]>20)
      assert(p.front[2][0]-p.rear[2][0]>20)
      continue
    }
    assert.deepEqual(p.front.slice(2),row(20).now.front.slice(2))
    if(src.id<31)assert.deepEqual(p.rear.slice(2),row(20).now.rear.slice(2))
    else if(src.id>=84)close(dist(p.rear[3],row(84).now.rear[3]),0)
    else assert(p.rear[3][1]<-5)
  }
  const {src,now}=row(88)
  assert(row(99).now.rear[2][1]>now.rear[2][1]+6)
  assert(now.rear[1][1]>-16)
  assert(Math.abs(heading(now.rear,1)[1])>165)
  const swapped=structuredClone(now)
  swapped.rear[1]=solve2(now.rear[0],[span(37,39),span(39,138)],now.rear[2],1)[1]
  assert.throws(()=>check(src,swapped),/Knee bends backwards/)
  const lifted=structuredClone(now)
  lifted.front[3][1]-=4
  assert.throws(()=>check(src,lifted),/Foot contact lost/)
})
