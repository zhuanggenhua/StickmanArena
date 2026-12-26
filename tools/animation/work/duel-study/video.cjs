// Uninterrupted real-time capture only. Do not synthesize additional frames.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
const [input,out]=process.argv.slice(2)
assert(input && out && path.isAbsolute(input) && path.isAbsolute(out))
const m=JSON.parse(fs.readFileSync(path.join(input,'manifest.json')))
assert(m.live&&!m.clean&&m.scene==='res://games/xubodang/classic/battle/battle.tscn')
const frames=m.frames
assert(frames.length>1 && frames[0].sec===0 && m.duration-frames.at(-1).sec<.1)
const list=frames.map(({elapsed,file},i)=>{
  assert(/^\d{4}\.png$/.test(file))
  const dt=i+1<frames.length?frames[i+1].elapsed-elapsed:m.duration-frames[i].sec
  assert(dt>0 && dt<.25)
  return 'file '+file+'\noption framerate 1000\nduration '+dt.toFixed(6)
}).join('\n')
fs.writeFileSync(path.join(input,'live.ffconcat'),'ffconcat version 1.0\n'+list+'\n')
execFileSync('ffmpeg',['-v','error','-y','-f','concat','-safe','0','-i','live.ffconcat','-fps_mode','vfr',
  '-enc_time_base','1:1000','-an','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart',out],{cwd:input})
const probe=JSON.parse(execFileSync('ffprobe',['-v','error','-select_streams','v:0','-show_entries','stream=nb_frames,width,height,duration','-of','json',out])).streams[0]
assert.equal(+probe.nb_frames,frames.length)
assert.equal(probe.width,1280)
assert.equal(probe.height,720)
assert(Math.abs(+probe.duration-frames.at(-1).elapsed)<.06)
console.log(m.id,m.rival,probe)
