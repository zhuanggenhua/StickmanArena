// Replay the isolated, final game viewport. Never composite the character
// onto the browser stage. The reference images keep their original capture IDs.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const convert=require('../duel-study/frames.cjs')
const study=require('./pose-study.json')
const [op,input]=process.argv.slice(2)
const output=path.join(__dirname,'../../outputs/guard-godot')
assert(input&&path.isAbsolute(input),'Expected an external capture root')
if(op==='source'){
  for(const key of ['j8Mqkb','eaT8RJ']){
    const dir=path.join(input,'guard-source-'+key)
    const times=JSON.parse(fs.readFileSync(path.join(dir,'times.json')))
    const refs=study.sourceTraces[key]
    assert.equal(times.length,Object.keys(refs).length)
    times.forEach((t,i)=>assert.equal(t,refs[i+'.jpg'].timeMs))
    convert(dir,path.join(output,key),times.length,true)
    console.log(key,times.length,'source frames')
  }
}else if(op==='battle'){
  const m=JSON.parse(fs.readFileSync(path.join(input,'manifest.json')))
  assert.equal(m.scene,'res://games/xubodang/classic/battle/battle.tscn')
  assert(!m.live&&m.side===0&&m.id==='002'&&['000','003'].includes(m.rival))
  const hit=m.rival==='000'
  assert.equal(m.frames.length,Math.ceil(m.duration*m.fps-1e-5)+1)
  const poses=[]
  for(const [i,f] of m.frames.entries()){
    assert.equal(f.file,String(i).padStart(4,'0')+'.png')
    const png=fs.readFileSync(path.join(input,f.file))
    assert.equal(png.readUInt32BE(16),1280)
    assert.equal(png.readUInt32BE(20),720)
    assert.equal(f.outfit,'martial')
    assert(Math.abs(f.sec-Math.min(m.duration,i/m.fps))<.00002)
    assert(f.motion==='MartialGuard'||f.motion==='Idle','Unexpected '+f.motion+' at '+i)
    const tick=f.motion==='MartialGuard'?f.frame:(i===0?0:60)
    assert(Number.isInteger(tick)&&tick>=0&&tick<=60)
    poses.push(tick)
  }
  assert(poses.some(p=>p>=12&&p<=30)&&poses.at(-1)===60)
  if(hit){
    assert(m.contact>0)
    assert(Math.abs(poses[Math.ceil(m.contact*m.fps-.0001)]-30)<=1,'Contact outside deflection')
    assert(poses.some(p=>p>=33&&p<=36))
  }else assert(!poses.some(p=>p>30&&p<42),'False recoil')
  const dest=path.join(output,(hit?'block':'ready')+(m.clean?'-clean':''))
  convert(input,dest,poses.length)
  fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify({scene:m.scene,id:m.id,rival:m.rival,fps:m.fps,
    contact:hit?m.contact:null,duration:m.duration,poses})+'\n')
  console.log(dest,poses.length,m.contact)
}else throw Error('Expected source or battle')
