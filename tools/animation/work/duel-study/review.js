// Only the review clock and the two study overlays live in the browser.
// The primary picture is always a complete frame read from the game viewport.
export const $ = id => document.getElementById(id)
export const file = i => String(i).padStart(4,'0')+'.webp'
export const json = async url => {
  const res = await fetch(url,{cache:'no-store'})
  if(!res.ok) throw Error(url+' '+res.status)
  return res.json()
}
export function overlay(row) {
  const dest = $('trace')
  dest.innerHTML = row.svg
  const svg = dest.querySelector('svg')
  const box = svg.viewBox.baseVal
  const img = document.createElementNS(svg.namespaceURI,'image')
  img.setAttribute('href',row.background)
  img.setAttribute('width',box.width)
  img.setAttribute('height',box.height)
  img.setAttribute('preserveAspectRatio','none')
  svg.prepend(img)
  if(row.crop) svg.setAttribute('viewBox',row.crop.join(' '))
}
function preload(url){
  const img = new Image()
  img.src = url
  return img.decode().then(()=>img)
}
export function player(load) {
  const body=document.body, seek=$('seek'), play=$('play')
  let id=0, run=0, last=0, pos=0, data, tick=-1, images=[]
  function pause(){
    cancelAnimationFrame(run)
    run=0
    play.textContent='播放'
  }
  function show(i){
    if(!data||tick===i)return
    const {root,manifest:m,rows}=data, row=rows[i]
    tick=i
    const active=data.events.findLastIndex(([,frame])=>frame<=i)
    for(const [index,button] of Array.from(stages.children).entries()){
      button.setAttribute('aria-pressed',String(index===active))
    }
    $('battle').src=root+file(i)
    if(row.old){
      $('oldBattle').src=row.old
      $('oldTime').textContent=row.oldTime+(rows[i-1]?.old===row.old?' 定格':'')
    }
    $('source').src=row.source
    $('rig').innerHTML=row.rig
    overlay(row)
    $('pose').textContent=row.pose
    $('segment').textContent=row.segment
    $('stamp').textContent=row.time+(rows[i-1]?.source===row.source?' 定格':'')
    $('status').textContent='F'+i+' · '+row.status
    $('note').textContent=body.dataset.layout==='compare'?'左侧或上方为新版，前后两次实机采集按同一回合时刻对齐。':row.note
    $('clock').value=Math.min(m.duration,i/m.fps).toFixed(3)+' / '+m.duration.toFixed(3)+' s'
    seek.value=i
    seek.setAttribute('aria-valuetext',$('clock').value)
    body.dataset.frame=i
    body.dataset.tick=m.poses[i]
  }
  function frame(t){
    const m=data.manifest
    pos+=Math.max(0,t-last)*Number($('speed').value)/1000
    last=t
    if(pos>=m.duration){
      if(!$('loop').checked){show(+seek.max);pause();return}
      pos%=m.duration
    }
    show(Math.round(pos*m.fps))
    run=requestAnimationFrame(frame)
  }
  function jump(i){
    pause()
    if(data)show(Math.max(0,Math.min(i,+seek.max)))
  }
  play.onclick=()=>{
    if(run){pause();return}
    if(tick===+seek.max)show(0)
    pos=tick/data.manifest.fps
    last=performance.now()
    play.textContent='暂停'
    run=requestAnimationFrame(frame)
  }
  $('prev').onclick=()=>jump(tick-1)
  $('next').onclick=()=>jump(tick+1)
  seek.oninput=()=>jump(+seek.value)
  const stages=document.createElement('div')
  stages.className='switches events'
  $('primary').after(stages)
  const modes=document.querySelectorAll('[data-mode]')
  for(const item of modes)item.onclick=()=>{
    body.dataset.layout=item.dataset.mode
    for(const b of modes)b.setAttribute('aria-pressed',String(item===b))
    const current=tick
    tick=-1
    if(current>=0)show(current)
  }
  async function open(){
    const version=++id
    pause()
    body.dataset.ready='false'
    play.disabled=seek.disabled=$('prev').disabled=$('next').disabled=true
    if($('replay'))$('replay').disabled=true
    $('status').textContent='读取实机与原片…'
    stages.replaceChildren()
    try{
      const result=await load($('scene')?.value)
      const {rows,manifest,root}=result
      if(version!==id)return
      if(rows.length!==manifest.poses.length||!rows.length)throw Error('帧数不一致')
      tick=-1
      data=result
      seek.max=rows.length-1
      for(const [label,frame] of result.events){
        const button=document.createElement('button')
        button.textContent=label
        button.onclick=()=>jump(frame)
        stages.appendChild(button)
      }
      show(0)
      // Decode in bounded batches. Keep a small working set on long recordings.
      const urls=[...new Set(rows.flatMap((r,i)=>[root+file(i),r.source,r.background,r.old]).filter(Boolean))]
      images=[]
      for(let start=0;start<urls.length;start+=8){
        if(version!==id)return
        const batch=await Promise.all(urls.slice(start,start+8).map(preload))
        if(version!==id)return
        images.push(...batch)
        if(images.length>48)images.splice(0,8)
        if(start===0)play.disabled=seek.disabled=$('prev').disabled=$('next').disabled=false
      }
      if(version!==id)return
      body.dataset.ready='true'
      play.disabled=seek.disabled=$('prev').disabled=$('next').disabled=false
      if($('replay'))$('replay').disabled=false
    }catch(e){
      if(version===id){
        pause()
        body.dataset.ready='error'
        play.disabled=seek.disabled=$('prev').disabled=$('next').disabled=true
        stages.replaceChildren()
        $('status').textContent='读取失败 · '+e.message
      }
      console.error(e)
    }
  }
  if($('scene'))$('scene').onchange=open
  if($('replay'))$('replay').onclick=()=>{
    pause()
    const rows=data.raw, start=performance.now(), dialog=$('original')
    dialog.showModal()
    $('close').onclick=()=>dialog.close()
    function animate(now){
      if(!dialog.open)return
      const time=(now-start)%(rows.at(-1).timeMs+40)
      const row=rows.findLast(r=>r.timeMs<=time)||rows[0]
      $('raw').src=row.source
      $('rawTime').textContent=row.timeMs+' ms'
      requestAnimationFrame(animate)
    }
    animate(start)
  }
  open()
}
