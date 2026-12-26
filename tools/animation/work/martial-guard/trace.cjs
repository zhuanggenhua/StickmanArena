// 002 挡 · 1P facing screen right. Original viewport starts at (342,177).
// Source IDs are raw capture names. Order by time; JPEGs completed out of order.
const times={
  eaT8RJ:[1,20,54,83,125,146,179,216,241,270,308,337,375,396,429,458,491,520,554,583,616,646,679,708,741,771,804,833,866,896,929,958,991,1020,1083,1116,1062,1191,1241,1271,1146,1312,1333,1366,1396,1429,1458,1491,1521,1558,1583,1616,1646,1679,1708,1741,1771,1808,1833,1866],
  j8Mqkb:[0,19,69,111,140,169,203,265,236,294,328,357,390,419,453,482,515,544,607,582,640,669,707,732,765,798,828,857,890,919,953,982,1015,1044,1078,1107,1169,1140,1203,1232,1265,1294,1328,1357,1390,1419,1453,1486,1515,1544,1578,1611,1640,1669,1703,1732,1765,1794,1828,1857,1890,1919,1953,1982,2015,2044,2078,2107]
}
// Right/left are anatomical. The gi V faces us, the raised shoulder is on
// screen right. Hidden entries name segments, numbered from the root.
const guard={
  trunk:[[435,464],[432,490],[428,532]],
  right:[[409,496],[405,527],[391,521]],
  left:[[459,497],[492,491],[467,465]],
  legR:[[415,534],[371,565],[364,598],[345,609]],
  legL:[[441,534],[476,570],[495,598],[513,608]],
  hidden:['right.0','right.1']
}
// The three idle drawings share the same planted feet. The shirt, pelvis
// and hands rise by different amounts as the knees extend.
function idle(lift){
  return {
    trunk:[[473,474-lift],[454,495-lift],[446,535-lift]],
    right:[[430,485-lift],[404,493-lift],[434,511-lift]],
    left:[[475,509-lift],[480,531-lift],[506,541-lift]],
    legR:[[432,538-lift],[380+lift,567],[368,596],[345,609]],
    legL:[[459,538-lift],[493-lift*.65,563],[492,596],[516,606]],
    hidden:['left.0']
  }
}
function sourcePose(clip,i){
  const timeMs=times[clip][i],hit=clip==='j8Mqkb'
  const raised=hit?timeMs>=357&&timeMs<=1515:timeMs>=375&&timeMs<=1191
  const overlap=hit&&i>=28&&i<=39
  const flash=hit&&i>=29&&i<=35
  const glare=hit&&i>=29&&i<=31
  // Registration from the rear boot and hair of 1P. Never apply these
  // displacements to Godot. The opposing fighter and camera also move.
  const travel=[129,141,128,120,104,92,80,68,60,52,56,48]
  const dx=!hit?0:i<11?120:i<27?121:i>38?48:travel[i-27]
  const high=hit?[3,4,52,53,54,64,65,66]:[5,6,7,42,43,44,54,55,56]
  const low=hit?[58,59,60]:[0,1,48,49,50]
  const view=raised?guard:idle(high.includes(i)?11:low.includes(i)?0:5)
  const trace={hidden:view.hidden.slice()}
  for(const name of ['trunk','left','right','legL','legR']){
    trace[name]=view[name].map(([x,y])=>[x+dx,y])
  }
  // A flare is not an observed limb. Omit covered chains entirely.
  const omitted=glare?['trunk','right','left','legL','legR']:
    overlap?['left',...(i<=35?['legL']:[])]:[]
  for(const chain of omitted)trace[chain]=[]
  const phase=!raised?'待机':glare?'闪白遮挡':flash?'挡中闪光':overlap?'近身接触':'站防'
  const note=glare?'强光遮住上身，未描补关节。':
    overlap?'对手、数字或蓝光遮住护额臂，受力回弹是设计补间。':
    raised?'左臂护额，右拳收腰。右肘被躯干遮挡，虚线为推测。':
    '原片待机微俯，左肩被上身遮住。适配稿接回现有舞装待机。'
  return {trace,actorBox:[315+dx,383,232,246],occluded:overlap,phase,note,timeMs}
}

function diagram(p,rig=false){
  const paths=[],outline='#0b1523',trunk='#f5f6fa',gold='#ffdb8a'
  const col={left:'#48d5da',legL:'#48d5da',legR:'#ff965b',right:'#ff965b',trunk}
  const pos=q=>q.map(x=>+x.toFixed(2)).join(',')
  const line=(a,b,c,w,dashed=false)=>{
    paths.push('<path d="M'+pos(a)+'L'+pos(b)+'" stroke="'+c+'" stroke-width="'+w+'"'+(dashed?' stroke-dasharray="4 4"':'')+'/>')
  }
  const dot=([x,y],r,c,edge=outline,w=1.5)=>{
    paths.push('<circle cx="'+(+x.toFixed(2))+'" cy="'+(+y.toFixed(2))+'" r="'+r+'" fill="'+c+'" stroke="'+edge+'" stroke-width="'+w+'"/>')
  }
  const stroke=(a,b,c,w,dashed=false)=>{
    line(a,b,outline,w+2.5,dashed)
    line(a,b,c,w,dashed)
  }
  function chain(name,start=0,end=p[name].length-1){
    const points=p[name],color=col[name]
    if(!points.length)return
    for(let i=start;i<end;i++){
      const hidden=p.hidden?.includes(name+'.'+i)
      stroke(points[i],points[i+1],color,hidden?2:rig?4.4:3,hidden)
    }
    for(let i=start;i<=end;i++){
      const ghost=p.hidden?.includes(name+'.'+i)&&p.hidden.includes(name+'.'+(i-1))
      dot(points[i],rig?5:4,ghost?'none':color,ghost?color:outline)
    }
  }
  const [head,neck,hip]=p.trunk
  if(rig){
    line([-129,0],[129,0],'#627588',1.3)
    line([0,-258],[0,9],'#44586b',1,true)
  }
  if(hip){
    for(const leg of [p.legL,p.legR]){
      if(!leg.length)continue
      line(hip,leg[0],trunk,2)
      const toe=leg[3],ankle=leg[2]
      line([ankle[0],toe[1]+4],[toe[0],toe[1]+4],gold,2.4)
    }
    chain('legL');chain('legR')
    chain('left',0,1)
    if(p.left.length&&p.right.length)stroke(p.left[0],p.right[0],trunk,2.1)
    if(rig){
      const v=[neck[0],neck[1]+17]
      line(p.right[0],v,gold,2);line(v,p.left[0],gold,2)
    }
    chain('trunk');chain('right')
    if(rig){
      dot(head,33,'#24394c',trunk,2.2)
      const a=(p.nod+p.turn)*Math.PI/180
      line([head[0]+8,head[1]],[head[0]+29*Math.cos(a),head[1]+29*Math.sin(a)],gold,3)
    }else dot(head,20,'none',trunk,1.8)
    chain('left',1,2)
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="'+(rig?'-155 -275 310 305':'0 0 1225 875')+'" fill="none" stroke-linecap="round" stroke-linejoin="round">'+paths.join('')+'</svg>'
}
function allTraces(){
  const traces={}
  for(const [clip,ms] of Object.entries(times)){
    traces[clip]={}
    const ids=ms.map((_,i)=>i).sort((a,b)=>ms[a]-ms[b])
    for(const id of ids){
      const row=sourcePose(clip,id)
      traces[clip][id+'.jpg']={...row,traceSvg:diagram(row.trace)}
    }
  }
  return traces
}
module.exports={guard,diagram,allTraces,sourcePose}
