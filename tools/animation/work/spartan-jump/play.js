const $=id=>document.getElementById(id)
async function start(){
  const s=window.STUDY, {lift,peak,landing,rows,body}=s
  const before=window.BEFORE_ARMS
  const main=document.querySelector('main')
  function extension([a,b,c]){
    const dist=([x,y],[u,v])=>Math.hypot(x-u,y-v)
    return (100*dist(a,c)/(dist(a,b)+dist(b,c))).toFixed(1)+'%'
  }
  if(before.rows.length!==rows.length||rows.some((r,i)=>r.id!==before.rows[i].id||s.height[i]!==before.height[i])
    ||before.body.binding.rig!==body.binding.rig||before.closeCrop!==s.closeCrop)
    throw Error('无法同步对照，旧版与新版的采样不匹配')
  const events=[
    [0,'戒备','项目衔接 · 原片助跑，目标从持盾戒备开始，双脚在原位。'],
    [4,'背盾','项目衔接 · 盾切到跑步背挂点并显示内面，右手始终握矛。'],
    [8,'下压','双脚承重，前倾压低重心，矛尖留在地面上方。'],
    [lift,'离地','脚底离开影子。没有独立起跳爆尘。'],
    [16,'蹬伸','身体拉开，长矛在腰下，左臂向前展开。'],
    [24,'提膝','收膝抬矛，圆盾随胸廓倾斜。'],
    [28,'展臂 F048','看持矛侧的肘部。旧版前臂折回肩头，修订后右手随原片向身后伸展。'],
    [32,'上举','手腕继续向上，肩和肘一起转动，长矛随手经过头盔。'],
    [peak,'顶点','身体接近最高点，矛从面前抬向头顶。'],
    [42,'举矛','右臂上举，左臂前伸，双腿逐步放下。'],
    [60,'落脚前','最后一帧腾空。矛仍在上方，地面还没有扬尘。'],
    [landing,'触地','右脚先落地。矛随身体换向，浅灰尘团从脚后贴地散开。'],
    [62,'屈肘 F082','原片在触地后屈肘收矛。收腕保留肘部空间，左臂在后方平衡。'],
    [68,'卸力','后脚踩稳，屈膝承重，矛尖下沉，余尘留在落点。'],
    [75,'回身','项目衔接 · 原片继续跑，目标原地起身，逐渐收回左手。'],
    [79,'回稳','项目衔接 · 圆盾回到手上，回到原待机。']
  ]
  const images=new Map()
  for(const {id} of rows){
    if(!images.has(id)){
      const image=new Image()
      image.src='reference/'+id+'.webp'
      images.set(id,image)
    }
  }
  const [stage,previous]=await Promise.all([createJumpStage($('stage'),s),createJumpStage($('oldStage'),before),
    ...Array.from(images.values(),img=>img.decode())])
  const timeline=$('seek'),n=rows.length
  timeline.max=n-1
  let t=0,playing=false,last,position=0,side='',request=0
  const buttons=events.map(([i,label])=>{
    const button=document.createElement('button')
    button.textContent=label
    button.onclick=()=>seek(i)
    $('events').append(button)
    return button
  })
  function show(i){
    t=i
    const {id,src:mark,index}=rows[i],p=s.poses[index],src=images.get(id).src
    const facing=$('mirror').checked?-1:1,key=facing===1?'r':'l'
    const options={view:$('view').value,facing,fx:$('fx').checked,bones:$('bones').checked}
    const comparing=main.classList.contains('compare')
    if(comparing){
      previous.show(i,options)
      $('oldStage').dataset.sample=previous.actor.verify(i,facing)
      $('oldFrame').textContent='F'+id
      $('oldReach').textContent='右臂伸展率 '+extension(before.poses[before.rows[i].index].joints.right)
      $('newReach').textContent='右臂伸展率 '+extension(p.joints.right)
    }
    stage.show(i,options)
    $('stage').dataset.sample=stage.actor.verify(i,facing)
    if(side!==key){
      side=key
      const items=[['正式待机',body.hashes.indexOf(body.idle[key])],['动作首帧',body[key][0]],['空中',body[key][peak]],['缓冲',body[key][68]],['收势',body[key].at(-1)]]
      if(items[0][1]!==items[1][1]||items[0][1]!==items[4][1])throw Error('待机与首尾采样不符')
      $('guards').replaceChildren(...items.map(([name,j])=>{
        const div=document.createElement('div'),im=new Image()
        im.src=body.images[j]
        div.append(im,name)
        return div
      }))
    }
    const centre=mark.trunk[1]
    const x=Math.round(centre[0]-174),y=Math.round(centre[1]-110)
    const pic='<image width="1920" height="1080" href="'+src+'"/>'
    for(const name of ['source','trace'])$(name).setAttribute('viewBox',[x,y,348,274].join(' '))
    $('source').innerHTML=pic
    $('trace').innerHTML='<g opacity=".55">'+pic+'</g>'+diagram(mark)
    $('rig').innerHTML='<g transform="scale('+facing+' 1)">'+diagram(p.joints,true)+'</g>'
    $('rig').setAttribute('viewBox',(facing<0?-258:-182)+' -296 440 342')
    $('whole').src=$('full').href=src
    $('frame').textContent='F'+id
    const sec=9.366033+id*1001/60000
    $('sourceTime').textContent='04:'+sec.toFixed(3).padStart(6,'0')
    $('trace').closest('article').querySelector('small').textContent=mark.measured?'实标':mark.hold?'沿用 F'+mark.key:'插值'
    const k=events.findLastIndex(([first])=>i>=first)
    buttons.forEach((b,j)=>b.setAttribute('aria-pressed',k===j))
    $('hint').textContent=events[k][2]
    $('phase').textContent=comparing?'F'+id:events[k][1]+' · '+(facing===1?'向右':'向左')
    $('vfx').textContent=!$('fx').checked?'已关闭特效':i>=landing&&i<landing+20?'落点浅灰尘':'无脚下特效'
    const {measured,actual,blend,clearance}=rows[i].audit
    $('residual').textContent='原片近臂伸展率 '+extension(mark.near)+'　矛角 '+measured.toFixed(2)+'°　回读 '+actual.toFixed(2)+
      '°　差值 '+Math.abs(actual-measured).toFixed(2)+'°　净空 '+clearance.toFixed(1)+
      ' 模型单位　'+(blend<1?'戒备衔接':mark.measured?'原片实标':mark.hold?'原姿保持':'描线插值')
    timeline.value=i
    $('clock').value=(i+1)+' / '+n+' · '+(i/60).toFixed(3)+' s'
    timeline.setAttribute('aria-valuetext',$('clock').value)
    document.body.dataset.tick=i
  }
  function pause(){cancelAnimationFrame(request);playing=false;$('play').textContent='播放'}
  function seek(i){pause();show(Math.max(0,Math.min(i,n-1)))}
  function animate(now){
    if(!playing)return
    position+=Math.max(0,now-last)*.06*Number($('speed').value)
    last=now
    if(position>=n&&!$('loop').checked){seek(n-1);return}
    position%=n
    if(Math.floor(position)!==t)show(Math.floor(position))
    request=requestAnimationFrame(animate)
  }
  $('prev').onclick=()=>seek(t-1)
  $('next').onclick=()=>seek(t+1)
  timeline.oninput=()=>seek(Number(timeline.value))
  for(const id of ['view','mirror','bones','fx'])$(id).onchange=()=>show(t)
  $('play').onclick=()=>{
    if(playing){pause();return}
    if(t===n-1)show(0)
    last=performance.now()
    position=t
    playing=true
    $('play').textContent='暂停'
    request=requestAnimationFrame(animate)
  }
  for(const mode of ['compare','study'])$(mode).onclick=()=>{
    const compare=mode==='compare'
    main.classList.toggle('compare',compare)
    $('compare').setAttribute('aria-pressed',String(compare))
    $('study').setAttribute('aria-pressed',String(!compare))
    $('version').textContent=compare?'修复后':'斯巴达舞装 · 001 跳'
    $('armNote').hidden=!compare
    show(t)
  }
  show(28)
  document.body.dataset.ready='true'
}
start().catch(e=>{$('hint').textContent=e.message;throw e})
