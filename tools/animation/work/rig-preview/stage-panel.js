// Shared stage pane. Sample indexes include calibrated Idle bookends,
// while the UI, reference and effects share only the exposure interval.
async function makeStagePanel(study,board,host,detail){
  const {body,rows}=study
  if(rows.length!==board.length||rows.some((r,i)=>r.id!==board[i].src.id||
    study.poses[r.index].id!==board[i].src.key))throw Error('采样帧号与标注不匹配')
  const slots={}
  for(const side of ['l','r']){
    const frames=body[side]
    if(frames.length!==rows.length+2||
       [frames[0],frames.at(-1)].some(k=>body.hashes[k]!==body.idle[side]))throw Error('待机校准失败')
    slots[side]=frames.slice(1,-1)
  }
  const stage=await createJumpStage(host,{...study,body:{...body,...slots}})
  const {camera,canvas,actor}=stage
  const ctx=detail.getContext('2d')
  function show(i,options,cut){
    const {facing}=options
    stage.show(i,options)
    host.dataset.sample=actor.verify(i,facing)
    host.dataset.tick=i
    if(!cut)return
    // Read the actual composite in the render call. Following the same
    // projection works for both facings, ground cameras and tracking views.
    const [x,y,w,h]=cut
    const project=(u,v)=>{
      const p=actor.root.localToWorld(new TournamentThree.Vector3(-facing*u,-v,0)).project(camera)
      return [(1+p.x)*canvas.width/2,(1-p.y)*canvas.height/2]
    }
    const [cx,cy]=project(x+w/2,y+h/2)
    const width=Math.min(canvas.width,Math.abs(project(x+w,y)[0]-project(x,y)[0]))
    const height=width*detail.height/detail.width
    const sx=Math.max(0,Math.min(canvas.width-width,cx-width/2))
    const sy=Math.max(0,Math.min(canvas.height-height,cy-height/2))
    ctx.drawImage(canvas,sx,sy,width,height,0,0,detail.width,detail.height)
  }
  return {show,stage}
}
