import {animationReference,mapSamples} from './reference.js?v=steady1'
import {makeClock} from './pacing.js?v=steady1'
import {createEffect} from './effect.js?v=steady1'

// Display frames belong to the 60 Hz battle clock. Film seconds are independent.
const beats=[
  {start:0,frame:14,label:'起势'}, {start:25,frame:50,label:'汇聚'},
  {start:60,frame:73,label:'后摆'},
  {start:76,frame:78,label:'下劈'}, {start:80,frame:86,label:'放出'},
  {start:92,frame:92,label:'命中'}, {start:98,frame:104,label:'贯穿'},
  {start:110,frame:130,label:'爆发'}, {start:145,frame:175,label:'回场'}
]
const beatAt=i=>beats.findLastIndex(b=>b.start<=i)
function timecode(t){
  const cs=Math.round(t*100)
  return String(Math.floor(cs/6000)).padStart(2,'0')+':'+(cs%6000/100).toFixed(2).padStart(5,'0')
}
const $=id=>document.getElementById(id)
const root='../../../outputs/sunlight-arc/'
const body=document.body
const source=$('source'),seek=$('seek'),play=$('play'),segment=$('segment')
const pace=$('pace')
const transport=[pace,play,$('next'),$('prev'),seek,source]
const layers=[...document.querySelectorAll('#layers input')]
const sliders=[...document.querySelectorAll('#sliders input')]
const settings={}
const options=new Map()
let plate,paint,last,fps,frame=130,cover=true,ticket=0,run=0
let activeImage,activeMask,clock,tick

async function read(path,as){
  const res=await fetch(root+path,{cache:'no-cache'})
  if(!res.ok)throw Error('读取失败 '+path+' ('+res.status+')')
  return res[as]()
}

// Cache compressed files once. Only retain decoded images around the playhead.
// A seek always waits for both images, then commits the pair in one paint.
const files=new Map(),images=new Map()
function file(path){
  if(!files.has(path))files.set(path,read(path,'blob').then(blob=>URL.createObjectURL(blob)))
  return files.get(path)
}
function decode(path){
  if(!images.has(path)){
    const pending=file(path).then(async url=>{
      const img=new Image()
      img.alt='同步对照画面'
      img.src=url
      await img.decode()
      return img
    })
    images.set(path,pending)
    if(images.size>48)images.delete(images.keys().next().value)
  }
  return images.get(path)
}
async function warm(paths){
  const queue=paths.filter(p=>!files.has(p))
  await Promise.all(Array.from({length:5},async()=>{
    while(queue.length)await file(queue.shift())
  }))
}
function platePath(i){return 'cinematic/'+plate.frames[i].file}
function maskPath(i){
  return i>=89&&i<=116?'cinematic/mask-'+String(i).padStart(4,'0')+'.png':null
}
function comparePath(i){
  const item=options.get(source.value)
  if(body.dataset.solo==='true')return null
  if(item.samples)return item.frames[i].file
  return source.value==='plate'?platePath(i):'battle/'+plate.frames[i].file
}
function prepare(i){
  const paths=new Set()
  for(let j=i+1;j<=i+14;j++){
    const k=j%(last+1)
    paths.add(platePath(k))
    paths.add(maskPath(k))
    paths.add(comparePath(k))
  }
  for(const path of paths)if(path)decode(path).catch(fail)
}
function fail(error){
  if(body.dataset.ready==='error')return
  pause()
  ticket++
  body.dataset.ready='error'
  $('status').textContent='加载失败'
  $('error').hidden=false
  $('error').textContent=error.message
  transport.forEach(el=>el.disabled=true)
  console.error(error)
}
function updateReference(i,img){
  const item=options.get(source.value)
  if(img!==$('reference').firstElementChild)$('reference').replaceChildren(img)
  if(!item.samples){
    $('stamp').textContent='F'+i+' · 同帧'
    return
  }
  const sample=item.frames[i]
  if(item.scope)$('note').textContent=item.scope(sample.t)
  $('stamp').textContent=[timecode(sample.t),sample.hold].filter(Boolean).join(' · ')
  const url=new URL(item.url)
  url.searchParams.set('t',sample.t)
  $('origin').href=url.href
}
async function show(at){
  const sample=clock.samples[at]
  const i=sample.pose
  const n=++ticket
  const path=comparePath(i)
  const [base,other,mask]=await Promise.all([decode(platePath(i)),path&&decode(path),maskPath(i)&&decode(maskPath(i))])
  if(n!==ticket)return
  paint(sample,base,settings,mask)
  activeMask=mask
  activeImage=base
  if(other)updateReference(i,other)
  const beat=beatAt(i)
  $('status').textContent='F'+i+' · '+beats[beat].label
  for(const [j,button] of Array.from($('beats').children).entries()){
    button.setAttribute('aria-pressed',String(j===beat))
  }
  frame=i
  tick=at
  seek.value=tick
  $('clock').value=sample.seconds.toFixed(3)+' / '+(clock.last/fps).toFixed(3)+' s'
  seek.setAttribute('aria-valuetext',$('clock').value)
  body.dataset.frame=i
  body.dataset.tick=tick
  prepare(i)
}
function pause(){
  cancelAnimationFrame(run)
  run=0
  play.textContent='播放'
}
function jump(i){
  pause()
  cover=false
  show(Math.min(clock.last,Math.max(0,i))).catch(fail)
}
function togglePlayback(){
  if(run){pause();ticket++;return}
  const beat=beatAt(frame)
  const start=segment.checked?clock.marks[beats[beat].start]:0
  const stop=(segment.checked?clock.marks[beats[beat+1]?.start]:null)??clock.last+1
  let position=cover||tick>=stop-1?start:tick
  let previous
  cover=false
  play.textContent='暂停'
  async function animate(now){
    const currentRun=run
    if(previous!==undefined)position+=Math.max(0,now-previous)*fps*Number($('speed').value)/1000
    previous=now
    if(position>=stop){
      if(!segment.checked&&!$('loop').checked){jump(clock.last);return}
      position=start+(position-start)%(stop-start)
    }
    const i=Math.floor(position)
    if(i!==tick)await show(i).catch(fail)
    if(currentRun===run)run=requestAnimationFrame(animate)
  }
  run=requestAnimationFrame(animate)
}
function compare(){
  const item=options.get(source.value)
  const label=item.samples?item.name+' · 选帧':item.name
  $('title').textContent=label
  $('note').textContent=item.note
  $('origin').hidden=!item.samples
  $('coverage').textContent=item.samples?
    timecode(item.samples[0].t)+' – '+timecode(item.samples.at(-1).t)+' · '+item.samples.length+' 帧':
    '经典单机 · '+plate.width+' × '+plate.height+' · '+fps+' Hz'
  if(!item.samples&&source.value==='battle')warm(plate.frames.map(f=>'battle/'+f.file)).catch(fail)
}
function tune(){
  settings.view=$('view').value
  for(const layer of layers)settings[layer.id]=layer.checked
  for(const slider of sliders){
    settings[slider.id]=Number(slider.value)
    slider.nextElementSibling.value=Math.round(settings[slider.id]*100)+'%'
  }
  if(activeImage)paint(clock.samples[tick],activeImage,settings,activeMask)
}
function setPace(){
  clock=makeClock(pace.value==='long',plate.contact*fps)
  seek.max=clock.last
  tick=clock.marks[frame]
}
function bind(){
  pace.onchange=()=>{
    pause()
    setPace()
    show(tick).catch(fail)
  }
  for(const {label,frame:i} of beats){
    const button=document.createElement('button')
    const number=document.createElement('small')
    button.dataset.frame=i
    button.setAttribute('aria-label',label)
    number.textContent='F'+i
    button.append(label,number)
    button.onclick=()=>jump(clock.marks[i])
    $('beats').append(button)
  }
  $('prev').onclick=()=>jump(tick-1)
  $('next').onclick=()=>jump(tick+1)
  play.onclick=togglePlayback
  seek.oninput=()=>jump(Number(seek.value))
  source.onchange=()=>{compare();show(tick).catch(fail)}
  $('solo').onclick=()=>{
    const solo=body.dataset.solo!=='true'
    body.dataset.solo=String(solo)
    $('solo').setAttribute('aria-pressed',String(solo))
    $('solo').textContent=solo?'同步对照':'只看试作'
    source.disabled=solo
    show(tick).catch(fail)
  }
  segment.onchange=()=>{
    const resume=!!run
    pause()
    cover=segment.checked
    if(resume)togglePlayback()
  }
  for(const el of [...layers,...sliders])el.oninput=tune
  $('view').oninput=()=>{
    const view=$('view').value
    if(view!=='game'&&view!=='values'&&(frame<=80||frame>=110||frame===89)){
      // The density pass only contains the travelling wave.
      settings.view=view
      jump(clock.marks[86])
    }else tune()
  }
  $('reset').onclick=()=>{
    for(const el of layers)el.checked=el.defaultChecked
    $("view").value="game"
    for(const el of sliders)el.value=el.defaultValue
    tune()
  }
  document.addEventListener('keydown',e=>{
    if(e.altKey||e.ctrlKey||e.metaKey||e.target.matches('select,input,textarea')||play.disabled)return
    if(e.code==='Space'&&!e.target.matches('button,a'))togglePlayback()
    else if(e.key==='ArrowLeft')jump(tick-1)
    else if(e.key==='ArrowRight')jump(tick+1)
    else if(e.key==='Home')jump(0)
    else if(e.key==='End')jump(clock.last)
    else return
    e.preventDefault()
  })
  document.addEventListener('visibilitychange',()=>{if(document.hidden)pause()})
}
async function start(){
  const [raw,studies,battle,world,times,angles]=await Promise.all(['cinematic/manifest.json','studies/sources.json','battle/manifest.json','cinematic/beam.json','times.json','studies/angles.json'].map(p=>read(p,'json')))
  plate={...raw,world}
  last=plate.frames.length-1
  fps=plate.fps
  if(battle.poses.length!==last+1||battle.poses.some((p,i)=>p!==i)||
    ['fps','duration','id','rival','contact'].some(k=>plate[k]!==battle[k]))throw Error('底片与上一版实机时间轴不一致')
  setPace()
  const sources=[animationReference(times),...[...angles,...studies].map(ref=>({
    ...ref,name:ref.id==='glowArcade'?'FGO 街机 · 编排':ref.name,
    samples:ref.samples.map(s=>({...s,file:'studies/'+s.file}))
  }))]
  for(const ref of sources)options.set(ref.id,{...ref,frames:mapSamples(ref,last+1)})
  options.set('battle',{name:'上一版 Godot 实机',note:'同回合固定全景，比较镜头、剑气穿出与爆发范围。'})
  options.set('plate',{name:'纯净底片',note:'关闭技能特效后采集的 Godot 战斗画面，可核对剑尖、握点和人物轮廓。'})
  for(const [id,item] of options)source.add(new Option(item.name,id))
  source.value='anime'
  compare()
  tune()
  const initial=Promise.all([decode(platePath(frame)),decode(comparePath(frame))])
  ;[paint]=await Promise.all([createEffect($('stage'),plate),initial])
  bind()
  await show(tick)
  if(body.dataset.ready==='error')return
  prepare(last) // The opening frames play first, even though the cover is F130.
  transport.forEach(el=>el.disabled=false)
  body.dataset.ready='true'
  await warm([...plate.frames.map(f=>'cinematic/'+f.file),...sources.flatMap(r=>r.samples.map(s=>s.file))])
}
window.addEventListener('pagehide',e=>{
  pause()
  if(e.persisted)return
  paint?.dispose()
  for(const pending of files.values())pending.then(URL.revokeObjectURL,()=>{})
})
start().catch(fail)
