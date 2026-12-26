// Pass the external capture directory from duel_study_capture.gd with
// clone 0 040 003 warrior mirror combat clean. No animation is solved here.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {execFileSync}=require('node:child_process')
const input=process.argv[2]
assert(input&&path.isAbsolute(input),'Expected an absolute Godot capture path')
const lens=process.argv[3]==='cinematic'
const output=path.join(__dirname,'../../outputs/sunlight-arc/',lens?'cinematic':'plate')
const m=JSON.parse(fs.readFileSync(path.join(input,'manifest.json'),'utf8'))
assert.equal(m.scene,'res://games/xubodang/classic/battle/battle.tscn')
assert(m.clean&&!m.live&&m.id==='040'&&m.rival==='003'&&m.side===0)
assert(m.fps===60&&m.duration===3.6&&m.frames.length===217)
assert.equal(Math.ceil(m.contact*m.fps),92)
const frames=m.frames.map((frame,i)=>{
  const stem=String(i).padStart(4,'0')
  assert.equal(frame.file,stem+'.png')
  assert(Math.abs(frame.sec-i/60)<.00002&&frame.outfit==='spartan')
  assert(i===216?frame.motion==='Idle':frame.motion==='SunlightArc'&&frame.frame===i)
  const png=fs.readFileSync(path.join(input,frame.file))
  assert(png.readUInt32BE(16)===1280&&png.readUInt32BE(20)===720)
  const row={file:stem+'.webp'}
  assert.equal('zoom' in frame,lens,'Mismatched camera track')
  if(lens){
    assert(frame.zoom>=1&&frame.zoom<=5)
    row.zoom=frame.zoom
  }
  for(const key of ['hand','tip','target','foot']){
    const pair=frame[key]
    assert(Array.isArray(pair)&&pair.length===2&&pair.every(Number.isFinite),key+' F'+i)
    row[key]=pair.map(x=>Math.round(x*100)/100)
  }
  return row
})
const release=frames[80]
assert(release.hand[0]<release.tip[0]&&release.tip[0]<release.target[0])
if(lens){
  for(let i=1;i<=74;i++){
    const {zoom,foot,tip}=frames[i],prev=frames[i-1]
    assert(zoom>=prev.zoom&&zoom-prev.zoom<.02&&zoom<=1.46,'charge zoom F'+i)
    assert(Math.hypot(...foot.map((n,j)=>n-prev.foot[j]))<8,'charge cut F'+i)
    assert(tip[1]>0&&foot[1]<720,'cropped charge F'+i)
  }
  assert(frames[84].foot[0]>0&&frames[84].target[0]>1280,'release shot')
  assert(frames[89].foot[0]<0&&frames[89].target[0]<1050,'receiver shot')
  assert(frames.at(-1).zoom===1)
}
if(!lens)assert(Math.abs(release.tip[1]-release.hand[1])<2)
assert(release.hand[1]<release.foot[1]&&frames[54].tip[1]<frames[54].hand[1])
fs.mkdirSync(output,{recursive:true})
execFileSync('ffmpeg',['-v','error','-y','-framerate','60','-i',path.join(input,'%04d.png'),
  '-frames:v',String(frames.length),'-c:v','libwebp','-quality',lens?'84':'56','-compression_level','4',
  '-start_number','0',path.join(output,'%04d.webp')])
const sizes=frames.map(f=>fs.statSync(path.join(output,f.file)).size)
assert(sizes.every(x=>x>0))
const {scene,clean,id,rival,fps,duration,contact}=m
fs.writeFileSync(path.join(output,'manifest.json'),
  JSON.stringify({scene,clean,id,rival,width:1280,height:720,fps,duration,contact,frames})+'\n')
console.log('Clean 040 plate',frames.length,'frames, max bytes',Math.max(...sizes),'release',release)
