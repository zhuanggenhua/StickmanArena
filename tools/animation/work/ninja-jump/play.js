const $=id=>document.getElementById(id)
async function start(){
  mountComparison()
  const s=window.STUDY, {lift,peak,landing,rows,body}=s
  const events=[
    [0,'戒备','从忍者舞装的正式待机进入。双脚站距沿用原骨架。'],
    [7,'下压','双脚支撑，双肘屈曲，右手收近腰侧。'],
    [lift,'离地','左膝提起，右腿向下。脚下白尘向两边掀开。'],
    [17,'散尘','白色尖峰裂成小团，停在起跳位置。'],
    [peak,'顶点','左臂在前，右臂在后。保持原片空中姿势，随后下降。'],
    [56,'下落','右脚在下，左腿仍然收起，身体前侧朝向镜头。'],
    [landing,'触地','双脚落回原位。浅金色尘弧从脚边展开，后半圈从鞋后穿过。'],
    [69,'缓冲','重心继续下降，手臂展开，双脚固定。'],
    [75,'回稳','回到忍者待机。浅金碎尘在脚边消散。']
  ]
  const images=new Map()
  for(const {id} of rows){
    if(!images.has(id)){
      const image=new Image()
      image.src='reference/'+id+'.webp'
      images.set(id,image)
    }
  }
  const [stage]=await Promise.all([createJumpStage($('stage'),s),...Array.from(images.values(),img=>img.decode())])
  let t=0,side='',replay
  const buttons=events.map(([i,label])=>{
    const button=document.createElement('button')
    button.textContent=label
    button.onclick=()=>replay?.seek(i)
    $('events').append(button)
    return button
  })
  function show(i){
    t=i
    const {id,ms,hair,index}=rows[i],p=s.poses[index],src=images.get(id).src
    const facing=$('mirror').checked?-1:1,key=facing===1?'r':'l'
    stage.show(i,{view:$('view').value,facing,fx:$('fx').checked,bones:$('bones').checked})
    $('stage').dataset.sample=stage.actor.verify(i,facing)
    if(side!==key){
      side=key
      const items=[['正式待机',body.hashes.indexOf(body.idle[key])],['动作首帧',body[key][0]],['空中',body[key][peak]],['缓冲',body[key][69]],['收势',body[key].at(-1)]]
      if(items[0][1]!==items[1][1]||items[0][1]!==items[4][1])throw Error('待机与首尾采样不符')
      $('guards').replaceChildren(...items.map(([name,j])=>{
        const div=document.createElement('div'),im=new Image()
        im.src=body.images[j]
        div.append(im,name)
        return div
      }))
    }
    const srcTop=[36,85,36,126][index]-1.17*hair
    const pic='<image x="-12.87" y="'+srcTop+'" width="1638" height="1228.5" href="'+src+'"/>'
    $('source').innerHTML=pic
    $('trace').innerHTML='<g opacity=".52">'+pic+'</g>'+diagram(p,false)
    const close=$('view').value==='close'
    const box=(node,bounds)=>$(node).setAttribute('viewBox',bounds.join(' '))
    // The trace shares the source coordinate transform, including its
    // vertical travel. Only the optional tracking view holds the character.
    box('source',close?[0,0,300,310]:[-12.87,srcTop,1638,1228.5])
    box('trace',close?[0,0,300,310]:[-12.87,srcTop+232,511,912])
    box('rig',close?[0,0,300,310]:[-108,-650,516,980])
    const y=close?0:-s.height[i]*(s.modelPerHeight??1.9)
    const floor=close?'':'<path d="M-92 282H392" stroke="#678399" stroke-width="2"/>'
    $('rig').innerHTML=floor+'<g transform="translate(0 '+y+')">'+diagram(p,true,close)+'</g>'
    $('whole').src=$('full').href=src
    $('frame').textContent='F'+id+(id===rows[i-1]?.id?' 定格':'')
    $('sourceTime').textContent=(ms>=0?'+':'')+ms+' ms'
    const k=events.findLastIndex(([first])=>i>=first)
    buttons.forEach((b,j)=>b.setAttribute('aria-pressed',k===j))
    $('hint').textContent=events[k][2]
    $('phase').textContent=events[k][1]+' · '+(facing===1?'向右':'参考反向')
    $('vfx').textContent=!$('fx').checked?'已关闭特效':i>=lift&&i<lift+14?'离地白尘':i>=landing&&i<landing+15?'落地浅金尘环':'无脚下特效'
  }
  for(const id of ['view','mirror','bones','fx'])$(id).onchange=()=>show(t)
  show(0)
  $('stage').dataset.ready='true'
  replay=await playBattle('ninja',rows.length,show)
}
start().catch(e=>{$('hint').textContent=e.message;throw e})
