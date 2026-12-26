const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const convert=require('../duel-study/frames.cjs')
const study=require('./pose-study.json')
const [op,input]=process.argv.slice(2)
const output=path.join(__dirname,'../../outputs/sunlight-arc')
assert(input&&path.isAbsolute(input),'Expected an external capture root')
const read=file=>JSON.parse(fs.readFileSync(path.join(input,file),'utf8'))
const write=(file,m)=>fs.writeFileSync(path.join(output,file),JSON.stringify(m)+'\n')
if(op==='source'){
  const records=read('timing.json')
  const dest=path.join(output,'source'), times={}
  fs.mkdirSync(dest,{recursive:true})
  let prev=-1
  for(const {path:name,t,state} of records){
    const file=path.basename(name)
    assert(/^\d{3}\.jpg$/.test(file)&&state[0]===t&&t>prev)
    times[t]=file
    prev=t
    fs.copyFileSync(path.join(input,file),path.join(dest,file))
  }
  for(const f of study.frames){
    assert(times[f.sourceTime])
    if(f.traceSource==='bilibili')assert.equal(f.traceFile,times[f.sourceTime])
    else assert(fs.existsSync(path.join(__dirname,'../../vfx-web/outputs/remaining/sun-reference',f.traceFile)))
  }
  write('times.json',times)
  console.log(records.length,'original reference frames')
}else if(op==='presentation'){
  const m=read('manifest.json')
  assert(m.scene==='res://games/xubodang/classic/battle/battle.tscn'&&!m.clean&&!m.live&&m.id==='040'&&m.rival==='003'&&m.side===0)
  assert(m.duration===3.6&&m.fps===60&&Math.ceil(m.contact*60)===92)
  const clock=require('./lab/pacing.js').makeClock(true,m.contact*60)
  assert.equal(m.frames.length,clock.samples.length)
  const poses=m.frames.map((frame,i)=>{
    const {phase,pose}=clock.samples[i]
    assert(Math.abs(frame.sec*60-phase)<.0001&&Math.abs(frame.display_sec*60-i)<.0001,'wrong time '+i)
    assert.equal(frame.file,String(i).padStart(4,'0')+'.png')
    assert.equal(frame.outfit,'spartan')
    assert(pose===216?frame.motion==='Idle':frame.motion==='SunlightArc'&&frame.frame===pose,'wrong body '+i)
    return pose
  })
  convert(input,path.join(output,op),poses.length)
  write(op+'/manifest.json',{scene:m.scene,id:m.id,rival:m.rival,fps:60,duration:clock.last/60,contact:m.contact,poses})
  console.log('Godot presentation',poses.length,'exposures')
}else if(op==='before'||op==='battle'){
  const m=read('manifest.json'), old=op==='before'
  assert.equal(m.scene,'res://games/xubodang/classic/battle/battle.tscn')
  assert(!m.clean&&m.live===old&&m.side===0&&m.id==='040'&&m.rival==='003')
  assert(m.fps===60&&m.duration===3.6&&m.contact>80/60&&m.contact<1.6)
  if(!old)assert.equal(m.frames.length,study.frames.length)
  const poses=[],seconds=[]
  for(const [i,f] of m.frames.entries()){
    assert.equal(f.file,String(i).padStart(4,'0')+'.png')
    const png=fs.readFileSync(path.join(input,f.file))
    assert.equal(png.readUInt32BE(16),1280)
    assert.equal(png.readUInt32BE(20),720)
    assert.equal(f.outfit,'spartan')
    assert(i===0?f.sec===0:f.sec>seconds.at(-1))
    seconds.push(f.sec)
    if(old)assert.equal(f.motion,'SunlightWeb')
    else{
      assert(Math.abs(f.sec-i/60)<.00002)
      if(i===216)assert.equal(f.motion,'Idle')
      else {
        assert.equal(f.motion,'SunlightArc')
        assert.equal(f.frame,i)
      }
      poses.push(i)
    }
  }
  assert(seconds.at(-1)>3.5)
  convert(input,path.join(output,op),m.frames.length)
  const manifest={scene:m.scene,id:m.id,rival:m.rival,fps:m.fps,duration:m.duration,contact:m.contact}
  write(op+'/manifest.json',old?{...manifest,seconds}:{...manifest,poses})
  console.log(op,m.frames.length,m.contact)
}else throw Error('Expected source, before or battle')
