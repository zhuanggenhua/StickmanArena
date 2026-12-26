// One presentation switch for all jump previews. Never restart the stage,
// create a second player, or change the exposure when switching layouts.
function mountComparison() {
  const main=document.querySelector('main')
  const tabs=main.querySelector('[data-layout-picker]')
  const grid=main.querySelector('.jump-grid')
  const panes=Array.from(grid.children,el=>el.dataset.pane)
  if(panes.join(',')!=='battle,stage,rig,trace,source')throw Error('缺少同步对照画面或顺序不符')
  function select(value) {
    main.dataset.layout=value
    for(const el of tabs.children)el.setAttribute('aria-pressed',String(el.value===value))
  }
  for(const [value,label] of [['all','完整对照'],['pair','实机与原片'],['stage','只看实机']]){
    const button=document.createElement('button')
    button.type='button'
    button.value=value
    button.textContent=label
    button.setAttribute('aria-pressed',String(value==='all'))
    button.onclick=()=>select(value)
    tabs.append(button)
  }
  main.dataset.layout='all'
}

// Native combat owns the time axis. Reference views hold on the first/last
// observation during the game's entry, shield transfer and return to idle.
const replayRoot=new URL('../../outputs/jump-godot/',document.currentScript.src)
async function playBattle(outfit,length,show,referenceReady){
  const el=id=>document.getElementById(id)
  const dir=new URL(outfit+'/',replayRoot)
  const range=el('seek'),play=el('play'),clock=el('clock'),image=el('battleFrame')
  const status=el('battleStatus')
  const controls=[range,play,el('next'),el('prev')]
  for(const button of controls)button.disabled=true
  try{
    const response=await fetch(new URL('manifest.json',dir))
    if(!response.ok)throw Error('找不到战斗记录')
    const m=await response.json()
    const {count,first,fps,ticks,intro,outro,landing,lift}=m
    if(m.outfit!==outfit||m.skill!=='001'||ticks!==length||first<intro||count<first+ticks+outro)
      throw Error('实机与参考的动作区间不匹配')
    const frames=Array.from({length:count},(_,i)=>{
      const frame=new Image()
      frame.src=new URL(String(i).padStart(4,'0')+'.webp',dir)
      return frame
    })
    image.src=frames[first-intro].src
    await Promise.all([referenceReady,...frames.map(frame=>frame.decode())])
    range.max=count-1
    let cursor=0,last=0,request=0,position=0
    function display(i){
      const tick=i-first
      const ref=Math.max(0,Math.min(ticks-1,tick))
      show(ref)
      const current=el('battleFrame')
      if(current!==frames[i]){
        frames[i].id='battleFrame'
        frames[i].alt=image.alt
        current.replaceWith(frames[i])
      }
      cursor=i
      range.value=i
      const label=tick<0?(tick< -intro?'切回战场':'换盾'):tick>=ticks?
        (tick<ticks+outro?'收盾':'回合结束'):tick<lift?'起势':tick<landing?'腾空':'落地与收势'
      status.textContent=label+' · '+(tick<0||tick>=ticks?'参考定格':'动作 '+(tick+1)+' / '+ticks)
      clock.value='实机 '+(i+1)+' / '+count+' · '+(i/fps).toFixed(3)+' s'
      range.setAttribute('aria-valuetext',clock.value)
      document.body.dataset.nativeFrame=i
      document.body.dataset.tick=ref
    }
    function pause(){
      cancelAnimationFrame(request)
      request=0
      play.textContent='播放'
    }
    function seek(i){pause();display(Math.min(count-1,Math.max(0,i)))}
    function step(now){
      position+=Math.max(0,now-last)*fps*Number(el('speed').value)/1000
      last=now
      if(position>=count&&!el('loop').checked)return seek(count-1)
      position%=count
      if(Math.floor(position)!==cursor)display(Math.floor(position))
      request=requestAnimationFrame(step)
    }
    play.onclick=()=>{
      if(request)return pause()
      if(cursor===count-1)display(0)
      position=cursor
      last=performance.now()
      play.textContent='暂停'
      request=requestAnimationFrame(step)
    }
    range.oninput=()=>seek(Number(range.value))
    el('next').onclick=()=>seek(cursor+1)
    el('prev').onclick=()=>seek(cursor-1)
    document.addEventListener('visibilitychange',()=>{if(document.hidden)pause()})
    for(const button of controls)button.disabled=false
    display(first-intro)
    document.body.dataset.ready='true'
    return {pause,seek:t=>seek(first+t)}
  }catch(error){
    status.textContent='实机载入失败 · '+error.message
    document.body.dataset.ready='error'
    throw error
  }
}
