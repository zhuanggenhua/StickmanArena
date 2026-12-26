// Package isolated viewport frames, plus *separate* source observations.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
const convert=require('../duel-study/frames.cjs')
const {build}=require('./build.cjs')
const [input,ninjaHit,ninjaReady,spartanHit,spartanReady]=process.argv.slice(2)
const output=path.join(__dirname,'../../outputs/guard-godot')
const sub=(...s)=>path.join(input,...s)
function reference(outfit,hit){
  const sp=outfit==='spartan',key=sp?'combat-tips':hit?'sNQYAL':'gCrAE9'
  const dir=path.join(output,key)
  fs.mkdirSync(dir,{recursive:true})
  if(sp){
    const p=sub('spFight24')
    return fs.readdirSync(p).filter(f=>f.endsWith('.jpg')&&+f.slice(0,-4)>=56.546&&+f.slice(0,-4)<=58.561)
    .sort().map(f=>{
      fs.copyFileSync(path.join(p,f),path.join(dir,f))
      return {timeMs:Math.round(parseFloat(f)*1000)-56546,file:key+'/'+f}
    })
  }
  const p=sub('guardPass4','guard-source-'+key)
  const times=require(path.join(p,'times.json')).slice(0,hit?99:72)
  execFileSync('ffmpeg',['-v','error','-y','-i',path.join(p,'%d.jpg'),'-vf','crop=1400:1050:254:177:exact=1',
    '-frames:v',String(times.length),'-c:v','libwebp','-quality','90','-start_number','0',path.join(dir,'%04d.webp')])
  return times.map((timeMs,i)=>({timeMs,file:key+'/'+String(i).padStart(4,'0')+'.webp'})).sort((a,b)=>a.timeMs-b.timeMs)
}
for(const [outfit,block,ready] of [['ninja',ninjaHit,ninjaReady],['spartan',spartanHit,spartanReady]]){
  for(const [scene,folder] of [['block',block],['ready',ready]]){
    const hit=scene==='block', dest=path.join(output,outfit,scene)
    const m=require(sub(folder,'manifest.json'))
    assert(m.id==='002'&&m.side===0&&m.scene==='res://games/xubodang/classic/battle/battle.tscn'&&!m.live)
    assert(m.rival===(hit?'000':'003'))
    assert(m.frames.length===Math.ceil(m.duration*m.fps-1e-5)+1)
    const poses=m.frames.map((f,i)=>{
      assert(f.outfit===outfit&&f.motion===(outfit==='ninja'?'NinjaGuard':'SpartanGuard'))
      assert(f.file===String(i).padStart(4,'0')+'.png')
      assert(hit||f.frame<=12||f.frame>=48)
      return f.frame
    })
    const contact=hit?Math.round(m.contact*m.fps):null
    if(hit)assert.equal(poses[contact],30)
    assert.equal(poses.at(-1),60)
    const data=build(outfit,false)
    const raw=reference(outfit,hit)
    assert.equal(raw.length,outfit==='spartan'?52:hit?99:72)
    convert(sub(folder),dest,poses.length)
    fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify({scene:m.scene,duration:m.duration,fps:m.fps,contact,poses,raw,rig:data.poses}))
    console.log(outfit,scene,poses.length,contact,raw.length)
  }
}
