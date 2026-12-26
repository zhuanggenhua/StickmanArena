const {test}=require('node:test')
const assert=require('node:assert/strict')
const {study,motion,solve,target,replay,errors,tolerance}=require('./build.cjs')
const {solve2,bend,fitWeapon,reduceKeys}=require('../rig-preview/motion-fit.cjs')
const {pt,rot,span,arm,foot}=require('../rig-preview/spartan-28.cjs')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const idle=require('../../../../assets/rigs/spartan_idle.json')
const raw=Buffer.from(motion.frames,'base64'),stride=rig.bones*24
const frame=i=>raw.subarray(i*stride,(i+1)*stride)
const distance=([x,y],[a,b])=>Math.hypot(x-a,y-b)
const near=(a,b)=>assert(Math.abs(a-b)<.0001,a+' vs '+b)
const worst=fields=>Math.max(...Object.values(fields))
const error=(v,t)=>worst(errors(solve(v,t).joints,solve(target(t),t).joints))

test('fixed length branches, singularity and unreachable targets',()=>{
  for(const side of [-1,1]){
    const chain=solve2([2,3],[5,5],[10,3],side)
    assert.equal(bend(chain),side)
    assert.deepEqual(chain[1],[6,3+3*side])
  }
  assert.throws(()=>bend(solve2([0,0],[4,6],[10,0],1)),/Straight/)
  for(const d of [1,11])assert.throws(()=>solve2([0,0],[4,6],[d,0],1),/outside/)
  assert.throws(()=>solve2([0,0],[4,6],[3,0]),/outside/)
})

test('an upward shaft can still drive the butt through the floor',()=>{
  const chain=[[0,-6],[3,-2],[6,1]]
  const settings={pitch:-30,ends:[10,-6],ground:0,margin:1}
  const result=fitWeapon(chain,settings)
  near(result[2][1],-4)
  assert.equal(bend(result),bend(chain))
  assert.deepEqual(result[0],chain[0])
  for(const i of [1,2])near(distance(result[i],result[i-1]),distance(chain[i],chain[i-1]))
  assert.equal(fitWeapon(chain,{...settings,ground:20}),chain)
  assert.throws(()=>fitWeapon(chain,{...settings,ground:-100}),/No room/)
})

test('preserve cuts and isolated peaks and reject invalid residuals',()=>{
  const samples=[0,0,8,8,8,12,8,8].map(x=>[x])
  const keys=reduceKeys(samples,[1,2],([v],t)=>Math.abs(v-samples[t][0]),0)
  assert.deepEqual(keys,[0,1,2,4,5,6,7])
  assert.throws(()=>reduceKeys(samples,[],()=>NaN,1),/residual/)
})

test('72 encoded poses keep the same costume, mounts, support and holds',()=>{
  assert.equal(raw.length,72*stride)
  assert(frame(0).equals(Buffer.from(idle.frames,'base64').subarray(0,stride)))
  assert(frame(71).equals(frame(0)))
  for(const [from,to] of [[0,5],[18,24],[40,47],[64,71]]){
    for(let t=from;t<=to;t++)assert(frame(t).equals(frame(from)))
  }
  for(let t=0;t<72;t++){
    const b=frame(t)
    assert.deepEqual(motion.orders[t],idle.orders[0])
    for(const id of [137,138])assert.deepEqual(pt(id,b),pt(id))
    for(const [a,c,d] of Object.values({...arm,...foot})){
      near(distance(pt(a,b),pt(c,b)),span(a,c))
      near(distance(pt(c,b),pt(d,b)),span(c,d))
    }
    assert.deepEqual(pt(143,b),pt(141,b))
    assert.deepEqual(pt(136,b),pt(142,b))
    assert(distance(pt(143,b),target(t).slice(4,6))<=tolerance)
    for(const r of [-96,205])assert(pt(136,b)[1]+r*Math.sin(rot(136,b)*Math.PI/180)<=-5+.0001)
  }
})

test('integer-only key selection misses the impact between ticks 24 and 25',()=>{
  const dense=study.rows.map((_,t)=>target(t))
  const coarse=reduceKeys(dense,study.anchors,error,tolerance).map(t=>[t,...dense[t]])
  for(let t=0;t<72;t++)assert(error(replay(t,coarse),t)<=tolerance)
  assert(error(replay(24.5,coarse),24.5)>3)
  assert(error(replay(24.5),24.5)<tolerance)
})

test('replay serialized keys alone, probing between the quarter-frame samples',()=>{
  const channels=JSON.parse(JSON.stringify(study.channels))
  assert(channels.length<study.rows.length)
  for(const f of study.anchors)assert(channels.some(([t])=>t===f))
  assert(study.report.initialMax>tolerance)
  let whole=0,half=0
  for(let i=0;i<=71*16;i++){
    const t=i/16,v=replay(t,channels),d=error(v,t)
    assert(d<=tolerance,'error '+d+' at '+t)
    if(i%16===0){
      assert(solve(v,t).raw.equals(frame(t)))
      whole=Math.max(whole,d)
    }else if(i%16===8)half=Math.max(half,d)
  }
  near(whole,study.report.maxError)
  near(half,study.report.midpointMax)
})
