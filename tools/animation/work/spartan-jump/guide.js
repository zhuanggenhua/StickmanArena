// Diagnostic diagrams only. None of these paths render the equipped actor.
function diagram(p,rig=false){
  const paper='#102031',gold='#ffdf8e',near='#ff965b',far='#48d5da',white='#ebf2fb'
  const lines=[]
  const stroke=(a,b,c,w=3,dash=false)=>lines.push('<path d="M'+a+'L'+b+'" stroke="'+c+'" stroke-width="'+w+'" '+(dash?'stroke-dasharray="5 5"':'')+'/>')
  const dot=(q,r,c)=>lines.push('<circle cx="'+q[0]+'" cy="'+q[1]+'" r="'+r+'" fill="'+c+'" stroke="'+paper+'" stroke-width="1.8"/>')
  const chain=(pts,color,dash=false)=>{
    for(let i=1;i<pts.length;i++){
      stroke(pts[i-1],pts[i],paper,7,dash);stroke(pts[i-1],pts[i],color,3.6,dash)
    }
    pts.forEach((q,i)=>dot(q,i===pts.length-1?5:4,color))
  }
  const [head,neck,hip]=p.trunk
  const [x,y]=p.shield
  function shield(){
    lines.push('<ellipse cx="'+x+'" cy="'+y+'" rx="'+(rig?37:27)+'" ry="'+(rig?45:34)+'" fill="#9e795839" stroke="'+gold+'" stroke-width="2" '+(rig?'':'stroke-dasharray="5 5"')+'/>')
  }
  if(rig){
    stroke([-186,0],[186,0],'#617588',1.4,p.air)
    stroke([0,-265],[0,0],'#32495d',1,true)
  }
  if(!p.guard)shield()
  chain(rig?p.left:p.far,far,!rig)
  chain(rig?p.legL:p.frontLeg,far,!rig)
  chain(rig?p.legR:p.nearLeg,near)
  chain(p.trunk,white)
  stroke((rig?p.left:p.far)[0],(rig?p.right:p.near)[0],white,3)
  if(rig){
    dot(head,32,'#273b50')
    stroke([head[0]+8,head[1]-6],[head[0]+28,head[1]-4],gold,4)
    stroke(p.left[0],[neck[0],neck[1]+14],white,2)
    stroke(p.right[0],[neck[0],neck[1]+14],white,2)
  }
  if(p.guard)shield()
  const [tip,butt]=p.spear
  stroke(tip,butt,paper,7);stroke(tip,butt,gold,3.5)
  const a=Math.atan2(butt[1]-tip[1],butt[0]-tip[0])
  for(const d of [-.31,.31])stroke(tip,[tip[0]+16*Math.cos(a+d),tip[1]+16*Math.sin(a+d)],gold,3)
  chain(rig?p.right:p.near,near)
  return '<g fill="none" stroke-linecap="round">'+lines.join('')+'</g>'
}
if(typeof module!=='undefined')module.exports=diagram
