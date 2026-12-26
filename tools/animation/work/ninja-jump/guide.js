// Diagnostic only. Never used to render the actor.
function diagram(frame,rig,showAxis=true){
  const p=rig?frame.joints:frame, scale=rig?1:1.17
  const [x,y]=rig?[150,282]:[0,frame.id==='sink'?126:frame.id==='load'?85:36]
  const pt=([a,b])=>[x+a*scale,y+b*scale]
  const color={left:'#48d5da',legL:'#48d5da',legR:'#ff965b',right:'#ff965b',trunk:'#f5f6f7'}
  const lines=[]
  const stroke=(a,b,c,w,dash=false)=>lines.push('<path d="M'+a+' L'+b+'" stroke="'+c+'" stroke-width="'+w+'" '+(dash?'stroke-dasharray="4 4"':'')+'/>')
  const dot=([a,b],r,c)=>lines.push('<circle cx="'+a+'" cy="'+b+'" r="'+r+'" fill="'+c+'" stroke="#142330" stroke-width="1.8"/>')
  const chain=name=>{
    const list=p[name].map(pt)
    list.forEach((q,i)=>{
      if(!i)return
      const hidden=!rig&&(frame.hidden.includes(name+'.'+i)||frame.hidden.includes(name+'.'+(i-1)))
      stroke(list[i-1],q,'#0b1d2b',7,hidden)
      stroke(list[i-1],q,color[name],3.6,hidden)
    })
    list.forEach((q,i)=>dot(q,i===list.length-1?5:4,color[name]))
  }
  const [h,n,k]=p.trunk.map(pt),r=pt(p.right[0]),l=pt(p.left[0])
  if(rig&&showAxis)stroke([12,282],[288,282],'#627585',1.3,frame.id==='flight')
  chain('left');chain('legL');chain('legR')
  stroke(r,l,'#142330',7);stroke(r,l,color.trunk,3)
  chain('trunk')
  if(rig){
    // Front zipper and eye line indicate torso and gaze.
    dot(h,35,'#263848')
    stroke([h[0]+9,h[1]-6],[h[0]+30,h[1]-3],'#ffdfa4',4)
    stroke([r[0],r[1]],[n[0],n[1]+14],color.trunk,2)
    stroke([l[0],l[1]],[n[0],n[1]+14],color.trunk,2)
  }
  chain('right')
  return '<g fill="none" stroke-linecap="round">'+lines.join('')+'</g>'
}
if(typeof module!=='undefined')module.exports=diagram
