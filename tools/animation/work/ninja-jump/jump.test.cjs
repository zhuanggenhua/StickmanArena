const {test}=require('node:test')
const assert=require('node:assert/strict')
const {motion,study}=require('./build.cjs')
const {rows,poses,lift,peak,landing,height}=study
const preview=require('../rig-preview/preview.cjs')
const raw=Buffer.from(motion.frames,'base64')
const stride=24*require('../../../../assets/rigs/martial/rig.json').bones

test('all original captures in presentation order, including reversed delivery pairs',()=>{
  assert.deepEqual([...new Set(rows.map(r=>r.id))],require('./reference/frames.json').map(r=>r[0]))
  assert.deepEqual([lift,peak,landing].map(i=>[rows[i].id,rows[i].ms]),[[18,61],[45,561],[72,1028]])
  assert(height.every((h,t)=>Number.isFinite(h)&&h>=0&&(t>lift&&t<landing?h>0:h===0)))
  assert.equal(Math.max(...height),height[peak])
  for(let i=lift+1;i<landing;i++)assert(Math.abs(height[i]-height[i-1])<27)
})

test('cannot play the ninja track with a different wardrobe or custom sleeve data',()=>{
  preview.equipped('ninja').validateMotion(motion)
  assert.throws(()=>preview.equipped('martial').validateMotion(motion))
  assert.throws(()=>preview.equipped('ninja').validateMotion({...motion,cloth_weights:{}}))
})

test('same anatomical chains as the pose board, airborne left knee and fixed ground contacts',()=>{
  for(const [t,row] of rows.entries()){
    const p=poses[row.index].joints
    function read(node,x=0){
      return [0,1].map(i=>{
        const at=j=>raw.readFloatLE(stride*t+24*node+4*(j+i))
        return at(4)+x*at(0)
      })
    }
    for(const [upper,elbow,hip,knee,ankle,arm,leg] of [[7,10,23,25,134,p.right,p.legR],[16,19,27,29,135,p.left,p.legL]]){
      const actual=[read(upper),read(elbow),read(elbow,2.24),read(hip),read(knee),read(ankle)]
      const expected=[...arm,...leg.slice(0,3)]
      actual.flat().forEach((v,j)=>assert(Math.abs(v-expected.flat()[j])<.001,'incorrect joint at '+t))
      if(row.index!==2)assert.deepEqual(read(ankle),ankle===134?[-68,-10]:[73,-10])
      else assert(p.legL[1][1]<p.legR[1][1])
    }
  }
})
