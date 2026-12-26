// node tier.cjs <output & event log> <previous capture root> <capture> [dig recapture]
const fs = require('node:fs')
const path = require('node:path')
const {execFileSync: run} = require('node:child_process')
const {pathToFileURL} = require('node:url')
const {renderSound} = require('./package.cjs')
const [dest, old, capture, dig=capture, guardCapture=capture] = process.argv.slice(2).map(x=>path.resolve(x))
const read = d=>JSON.parse(fs.readFileSync(path.join(d,'events.json'),'utf8'))
const refs = path.resolve(__dirname,'../../vfx-web/outputs/remaining')
const jobs = read(dest).slice(0,3)
const shields=jobs[0]?.pair==='013-012'
const expected=shields?['013-012','020-021','021-002']:['010-012','011-012','012-003']
if(expected.some((pair,i)=>jobs[i]?.pair!==pair))throw Error('Unexpected or incomplete tier batch')
const ids=new Set(expected.flatMap(pair=>pair.split('-')).filter(id=>id!=='002'&&id!=='003'))
run('python',['-B','-X','utf8',path.resolve(__dirname,'../../../rig/check_action_sources.py'),...ids],{stdio:'inherit'})
const root=path.resolve(__dirname,'../../../..')
const sources=JSON.parse(fs.readFileSync(path.join(root,'tools/rig/action_sources.json'),'utf8'))
function segment(s,label){
  const [start,end]=s.span
  if(!s.keys || s.keys.length<2 || s.keys.some(([tick,n],i)=>!Number.isFinite(tick)||!Number.isFinite(n)||
      n<start || n>end || (i && (tick<=s.keys[i-1][0]||n<s.keys[i-1][1]))))
    throw Error('Missing or invalid source mapping '+label)
  if(!Number.isInteger(start)||!Number.isInteger(end)||end-start+1!==s.span[2])
    throw Error('Expected continuous numbered frames '+label)
  if(s.gif)run('ffmpeg',['-v','error','-y','-i',path.resolve(root,s.gif),'-vsync','0','-start_number','0',path.join(dest,label+'-%03d.png')])
  const dir=s.gif?dest:path.resolve(root,s.frames)
  const prefix=s.gif?label+'-':s.prefix||'',suffix=s.gif?'.png':s.suffix||'.jpg'
  const names=fs.readdirSync(dir).filter(f=>f.startsWith(prefix)&&f.endsWith(suffix))
  const frames=Array.from({length:end-start+1},(_,i)=>{
    const name=names.find(f=>Number(f.slice(prefix.length,-suffix.length))===i+start)
    if(!name)throw Error('Missing original frame '+label+' '+(i+start))
    const p=path.join(dir,name)
    return pathToFileURL(p).href
  })
  return {frames,keys:s.keys,start,name:s.required.join(' · '),review:s.review,source:s.source}
}
for(const job of jobs){
  const id=job.pair.slice(0,3)
  if(id==='010')continue
  for(const track of ['motion','fx']){
    const ref=sources[id][track]
    if(id==='012' && track==='fx' && !ref.keys)ref.keys=[[62,0],[72,5],[job.impact*60,11],[101,30]]
    job[track]=(ref.segments||[ref]).map((s,k)=>segment(s,id+'-'+track+'-'+k))
  }
}
if(!shields){
  const guard=path.resolve(root,sources['010'].motion.frames)
  jobs[0].guard=fs.readdirSync(guard).filter(f=>f.endsWith('.jpg')).sort().map(f=>[parseFloat(f),pathToFileURL(path.join(guard,f)).href])
}
const args = []
for (const [i,job] of jobs.entries()){
  const src = i===0 ? guardCapture : i===1 ? dig : capture
  const frames = read(src).find(r=>r.pair===job.pair).frames
  const duration = job.length + job.holds.reduce((t,h)=>t+h.extra,0)
  if (Math.ceil(duration*30-1e-6)!==frames) throw Error('Clock mismatch '+job.pair)
  const file = job.pair+'-sound.mp4'
  const stage = path.join(dest,job.pair)
  fs.mkdirSync(stage,{recursive:true})
  if(!renderSound(job.sounds,stage,frames/30))throw Error('Missing cues')
  run('ffmpeg',['-v','error','-y','-framerate','30','-i',path.join(src,job.pair+'-%03d.png'),'-i',path.join(stage,'mix.wav'),'-frames:v',String(frames),'-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-movflags','+faststart',path.join(dest,file)])
  args.push('-i',path.join(dest,file))
  job.video=file
  const prev=fs.existsSync(path.join(old,job.pair+'-000.png')) ? old : path.join(old,['guardFinal','ground','movie'][i])
  if(fs.existsSync(path.join(prev,'events.json'))){
    const prior=read(prev).find(r=>r.pair===job.pair)
    const count=prior.frames
    const ticks=row=>[row.impact,...row.holds.flatMap(h=>[h.at,h.extra])].map(t=>Math.round(t*30))
    if(shields){
      const reflect=prior.sounds.find(s=>['012.reflect','013.reflect'].includes(s.key))
      let intercept=prior.intercept
      if(reflect && !intercept){
        intercept=reflect.at
        for(const h of prior.holds)intercept-=Math.min(h.extra,Math.max(0,intercept-h.at))
      }
      job.oldClock={impact:prior.impact,holds:prior.holds,intercept}
      if(i===0 && (!intercept || !job.intercept))throw Error('Missing reflection intercept')
      if(!prior.impact || !job.impact || !Number.isInteger(count))throw Error('Missing previous contact '+job.pair)
    }else if(prev===old && (count!==frames || JSON.stringify(ticks(prior))!==JSON.stringify(ticks(job)) ||
      JSON.stringify(prior.cues)!==JSON.stringify(job.cues)))
      throw Error('Different event clocks, align by event before comparing '+job.pair)
    job.before=Array.from({length:count},(_,k)=>{
      const p=path.join(prev,job.pair+'-'+String(k).padStart(3,'0')+'.png')
      if(!fs.existsSync(p))throw Error('Missing previous frame '+p)
      return [k/30,pathToFileURL(p).href]
    })
    job.continuous=true
  }else{
    job.before=read(old).find(r=>r.pair===job.pair).frames.map((t,k)=>[t,pathToFileURL(path.join(old,job.pair+'-'+String(k).padStart(2,'0')+'.png')).href])
  }
}
run('ffmpeg',['-v','error','-y',...args,'-filter_complex','[0:v][0:a][1:v][1:a][2:v][2:a]concat=n=3:v=1:a=1','-c:v','libx264','-crf','16','-c:a','aac','-movflags','+faststart',path.join(dest,'battle.mp4')])
const html=fs.readFileSync(path.join(__dirname,'tier.html'),'utf8')
const base=pathToFileURL(refs).href
fs.writeFileSync(path.join(dest,'review.html'),html.replace('/*EVENTS*/',()=>JSON.stringify(jobs).replaceAll('<','\\u003c')).replace('/*ROOT*/',base)
  .replace('<!--source-->',shields?'<script src="'+base+'/warrior.js"></script>':''))
