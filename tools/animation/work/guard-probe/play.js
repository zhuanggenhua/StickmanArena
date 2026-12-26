const $=id=>document.getElementById(id)
function createJumpLanding(){return {show(){}}} // Kinematic exercise, no effect track.
async function start(){
  const s=window.STUDY,{report,rows,poses,selected}=s
  const stage=await createJumpStage($('stage'),s)
  const events=[[0,'戒备'],[10,'提盾'],[18,'架稳'],[24,'受力前'],[27,'卸力'],[32,'回弹'],[40,'再次架稳'],[55,'撤盾'],[64,'回到待机']]
  const labels={trunk:'躯干',right:'右臂',left:'左臂',legR:'右腿',legL:'左腿',shield:'盾心',spear:'矛端'}
  const n=rows.length
  let t=0,raf=0,prev,clock
  $('seek').max=n-1
  $('keys').textContent=selected.length+' 键'
  $('summary').textContent='只保留设计节点时，整帧最大误差 '+report.initialMax.toFixed(2)+'。补键后整帧最大误差 '+report.maxError.toFixed(2)+'，半帧最大误差 '+report.midpointMax.toFixed(2)+'。半帧按连续曲线计算，网页播放为 60 Hz。'
  const buttons=events.map(([i,name])=>{
    const b=document.createElement('button')
    b.textContent=name
    b.onclick=()=>seek(i)
    $('events').append(b)
    return b
  })
  const x=i=>5+10*i
  const peak=r=>Math.max(...Object.values(r.residuals))
  $('plot').innerHTML='<path d="M0 14 H720" stroke="#edb577"/>'+
    selected.map(i=>'<path d="M'+x(i)+' 0v8" stroke="#b9c7d7"/>').join('')+
    '<polyline fill="none" stroke="#48d5da" stroke-width="2" points="'+rows.map((r,i)=>x(i)+','+(59-30*peak(r))).join(' ')+'"/><path id="marker" d="M0 0v66" stroke="white"/>'
  $('plot').onclick=e=>seek(Math.floor((e.clientX-$('plot').getBoundingClientRect().left)*n/$('plot').clientWidth))
  function show(i){
    t=i
    const row=rows[i],p=poses[row.index].joints,facing=$('mirror').checked?-1:1
    for(const id of ['goal','fit']){
      $(id).setAttribute('viewBox',(facing===1?-166:-225)+' -270 391 300')
      $(id).innerHTML='<g transform="scale('+facing+' 1)">'+diagram(id==='goal'?row.goal:p,true)+'</g>'
    }
    stage.show(i,{view:$('view').value,facing,bones:$('bones').checked,fx:false})
    $('stage').dataset.sample=stage.actor.verify(i,facing)
    const k=events.findLastIndex(([t])=>t<=i)
    buttons.forEach((b,j)=>b.setAttribute('aria-pressed',j===k))
    $('phase').textContent=events[k][1]+' · F'+i
    $('metrics').textContent=Object.entries(row.residuals).map(([k,d])=>labels[k]+' '+d.toFixed(2)).join('　')+'　矛端净空 '+row.audit.clearance.toFixed(1)
    $('marker').setAttribute('transform','translate('+x(i)+' 0)')
    $('seek').value=i
    $('clock').value=(i+1)+' / '+n+' · '+(i/60).toFixed(3)+' s'
    document.body.dataset.tick=i
  }
  function pause(){cancelAnimationFrame(raf);raf=0;$('play').textContent='播放'}
  function seek(i){pause();show(Math.max(0,Math.min(i,n-1)))}
  function step(now){
    clock+=Math.max(0,now-prev)*.06*Number($('speed').value)
    prev=now
    if(clock>=n&&!$('loop').checked){seek(n-1);return}
    clock%=n
    if(Math.floor(clock)!==t)show(Math.floor(clock))
    raf=requestAnimationFrame(step)
  }
  $('play').onclick=()=>{
    if(raf){pause();return}
    if(t===n-1)show(0)
    clock=t;prev=performance.now();$('play').textContent='暂停'
    raf=requestAnimationFrame(step)
  }
  $('prev').onclick=()=>seek(t-1)
  $('next').onclick=()=>seek(t+1)
  $('seek').oninput=()=>seek(+$('seek').value)
  for(const id of ['view','bones','mirror'])$(id).onchange=()=>show(t)
  show(18)
  document.body.dataset.ready='true'
}
start().catch(e=>{$('summary').textContent=e.message;throw e})
