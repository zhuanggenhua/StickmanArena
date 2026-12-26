const {test}=require('node:test')
const assert=require('node:assert/strict')
const fs=require('node:fs'),vm=require('node:vm')
const script=(file,name)=>vm.runInNewContext(fs.readFileSync(require.resolve(file),'utf8')+'\n'+name)
const T=script('../spartan-28/three-bundle.js','TournamentThree')
const landing=script('./dust.js','createJumpLanding')
const {sheet}=require('./board/build.cjs')

function fixture(){
  const study={
    landing:sheet.findIndex(({src})=>src.id===81),modelPerHeight:1.9,
    rows:sheet.map((_,index)=>({index})),
    poses:sheet.map(({now})=>({joints:{legR:now.front,legL:now.rear}}))
  }
  const camera={position:{x:0,z:10}}
  const {group,show}=landing(T,new T.Scene(),study,.019,camera)
  function snapshot(id,facing=1,enabled=true){
    show(id-20,enabled,facing)
    if(!group.visible)return []
    return Array.from(group.children).filter(m=>m.visible).map(m=>({
      x:m.position.x*group.scale.x,y:m.position.y*group.scale.y,
      z:m.position.z*group.scale.z,alpha:m.material.opacity,order:m.renderOrder
    }))
  }
  return {camera,snapshot}
}

test('F081–100 dust stays behind the lead toe and trails past the planted rear foot',()=>{
  const {snapshot}=fixture()
  const {front,rear}=sheet[84-20].now
  const heel=front[2][0]*.01,back=rear[3][0]*.01
  for(const {src} of sheet){
    const particles=snapshot(src.id)
    assert.equal(particles.length>0,src.id>=81&&src.id<=100,'F'+src.id)
    assert(particles.every(p=>p.x<=heel+.04&&p.y>0&&p.y<.26&&p.alpha>0&&p.alpha<=1))
  }
  assert(snapshot(81).some(p=>Math.abs(p.x-heel)<.05))
  assert(snapshot(84).some(p=>Math.abs(p.x-back)<.05))
  assert(snapshot(90).every(p=>p.x<back))
  assert(snapshot(95).length<snapshot(88).length)
  assert(snapshot(100).every(p=>p.alpha<.15))
})

test('seeking repeats the dust, mirroring keeps ground scale and camera changes depth order only',()=>{
  const {camera,snapshot}=fixture()
  const front=snapshot(88)
  assert(front.some(p=>p.order===90)&&front.some(p=>p.order===110))
  assert.equal(snapshot(88,1,false).length,0)
  snapshot(95)
  assert.deepEqual(snapshot(88),front)
  assert.deepEqual(snapshot(88,-1),front.map(p=>({...p,x:-p.x})))
  camera.position.x=5
  camera.position.z=5*Math.sqrt(3)
  const slant=snapshot(88)
  assert(slant.some((p,i)=>p.order!==front[i].order))
  assert.deepEqual(slant.map((p,i)=>({...p,order:front[i].order})),front)
})
