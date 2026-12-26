// Run with node --test tools/animation/work/martial-jump/reuse.test.cjs
const {test}=require('node:test')
const assert=require('node:assert/strict')
const {study,motion}=require('./build.cjs')
const {validateMotion,check}=require('../rig-preview/preview.cjs')
const {adapt}=require('./adapt.cjs')
const frames=require('./poses.cjs')
const rig=require('../../../../assets/rigs/martial/rig.json')
const idle=require('../../../../assets/rigs/martial_idle.json')
const {body}=study
const raw=Buffer.from(motion.frames,'base64')
const stride=rig.bones*24

test('the original private renderer and its sleeve overrides cannot enter the pose track',()=>{
  const weights=structuredClone(idle.cloth_weights)
  const row=weights[7].find(r=>r.length===2)
  row[1][3]*=.17
  row[0][3]=1-row[1][3]
  for(const patch of [{cloth_weights:weights},{cloth_delta:{}},{textures:['private']},{parts:rig.parts}]){
    assert.throws(()=>validateMotion({...motion,...patch}),/only supply poses/)
  }
  assert.throws(()=>check({parts:rig.parts,textures:[],keys:[]},motion),/private costume/)
  const altered=structuredClone(frames[1])
  altered.target.pitch=35
  assert.throws(()=>adapt(altered),/rigid pose/)
})

test('a jump cannot omit stock legs, scale the body, or substitute guard pixels',()=>{
  const orders=structuredClone(motion.orders)
  orders[19]=orders[19].filter(id=>id<2||id>5)
  assert.throws(()=>validateMotion({...motion,orders}),/body layer/)
  const damaged=Buffer.from(raw)
  damaged.writeFloatLE(0,19*stride+5*24+4)
  assert.throws(()=>validateMotion({...motion,frames:damaged.toString('base64')}),/bind shape/)
  const r=body.r.slice()
  r[0]=r[19]
  assert.throws(()=>check({...body,r},motion),/Guard differs/)
  assert.throws(()=>check({...body,binding:{...body.binding,player:'custom'}},motion),/Stale/)
})

test('the actual 05_03 shoulders, elbows, leg joints, ankles and head follow the reviewed sketch',()=>{
  const ids=study.track.flatMap(s=>Array(s.ticks).fill(s.index))
  assert.equal(ids.length,66)
  ids.forEach((key,t)=>{
    const p=study.poses[key].joints
    const joint=(n,expected,x=0,y=0)=>{
      for(let i=0;i<2;i++){
        const f=j=>raw.readFloatLE(t*stride+n*24+4*(j+i))
        assert(Math.abs(f(4)+x*f(0)+y*f(2)-expected[i])<.001,'tick '+t+', bone '+n)
      }
    }
    joint(30,p.trunk[0],.44,-.55)
    joint(5,p.trunk[2])
    for(const [a,b,c,d,e,side,leg] of [[7,10,23,25,134,p.right,p.legR],[16,19,27,29,135,p.left,p.legL]]){
      joint(a,side[0]);joint(b,side[1])
      joint(c,leg[0]);joint(d,leg[1]);joint(e,leg[2])
    }
    for(const side of ['r','l']){
      assert.equal(body.hashes[body[side][t]]===body.idle[side],t<6||t>=60)
    }
  })
})
