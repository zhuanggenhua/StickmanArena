// Publish only full game viewports from jump_battle_capture.gd. Verify the
// same native track used by battle before registering frames in the preview.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {execFileSync}=require('node:child_process')
const arc=require('../../../../games/xubodang/shared/skills/jump_arc.json')
const apex=arc.indexOf(Math.max(...arc))
const {sheet}=require('../spartan-jump/board/build.cjs')
const spartan=require('../spartan-jump/perform.cjs')
const {modelPerHeight}=require('./spartan-28.cjs')
function expectedHeight(t,{rise,peak,landing}){
  if(t<rise||t>=landing)return 0
  const sample=t<=peak?(t-rise)*apex/(peak-rise):
    apex+(t-peak)*(arc.length-1-apex)/(landing-1-peak)
  const i=Math.floor(sample)
  return arc[i]+(sample-i)*(arc[Math.ceil(sample)]-arc[i])
}
const input=process.argv[2]
assert(input,'Expected external full capture directory')
const output=path.resolve(__dirname,'../../outputs/jump-godot')
function verify(outfit){
  const folder=path.join(input,outfit)
  const meta=JSON.parse(fs.readFileSync(path.join(folder,'manifest.json'),'utf8'))
  const clip=require('../../../../assets/rigs/'+outfit+'_jump.json')
  const {scene,skill,first,count,frames,ticks,landing,lift,fps,peak,intro,outro}=meta
  assert.equal(scene,'res://games/xubodang/classic/battle/battle.tscn')
  assert.equal(skill,'001')
  assert.equal(meta.outfit,outfit)
  assert(!meta.sparse && !meta.live && frames.length===count && first>=intro && first+ticks+outro<=count)
  assert(!('height' in clip)&&!('model_per_height' in clip),'001 vertical travel belongs to battle')
  assert.deepEqual([ticks,lift,peak,landing,intro,outro],[clip.orders.length,clip.lift,clip.peak,clip.landing,clip.intro,clip.outro])
  assert(Math.abs(fps-clip.fps)<.0001)
  assert(Math.abs(frames[first+peak].height-arc[apex])<.001,outfit+' wrong jump apex')
  frames.forEach((frame,i)=>{
    assert.equal(frame.index,i)
    assert.equal(frame.file,String(i).padStart(4,'0')+'.png')
    const png=fs.readFileSync(path.join(folder,frame.file))
    assert.equal(png.readUInt32BE(16),1280)
    assert.equal(png.readUInt32BE(20),720)
    const t=i-first
    if(t<0||t>=ticks)return
    assert.equal(frame.motion,'Jump')
    assert.equal(frame.tick,t)
    assert.equal(frame.rig_frame,t)
    assert(Math.abs(frame.height-expectedHeight(t,clip))<.001,outfit+' wrong travel at tick '+t)
    if(outfit==='spartan'){
      // Recheck both soles and the spear with the recorded arena displacement.
      spartan.validate(spartan.supportFit(sheet[t].now),spartan.frames[t+1],spartan.order,frame.height/modelPerHeight)
    }
  })
  return {scene,skill,outfit,first,count,ticks,lift,peak,landing,intro,outro,fps}
}
// Check the entire set before writing anything. A stale capture from one
// outfit must never leave a mixture of old and new replays in the hub.
const verified=['spartan','martial','ninja'].map(verify)
for(const manifest of verified){
  const {outfit,count,fps,first}=manifest
  const folder=path.join(input,outfit)
  const dest=path.join(output,outfit)
  if(process.argv.includes('--check')){
    assert.deepEqual(JSON.parse(fs.readFileSync(path.join(dest,'manifest.json'),'utf8')),manifest)
  }else{
    fs.mkdirSync(dest,{recursive:true})
    execFileSync('ffmpeg',['-loglevel','error','-y','-framerate',String(fps),'-i',path.join(folder,'%04d.png'),
      '-frames:v',String(count),'-c:v','libwebp','-quality','90','-compression_level','3','-start_number','0',path.join(dest,'%04d.webp')])
  }
  for(let i=0;i<count;i++)assert(fs.statSync(path.join(dest,String(i).padStart(4,'0')+'.webp')).size>0)
  if(!process.argv.includes('--check'))fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify(manifest)+'\n')
  console.log(outfit,count,'full game frames, tick 0 at',first)
}
