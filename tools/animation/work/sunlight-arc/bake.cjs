// 040 · 28_02. Store only original bone matrices, layer order and sockets.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const {pt,span,angle,arm:equippedArms}=require('../rig-preview/spartan-28.cjs')
const {solve2,angles}=require('../rig-preview/motion-fit.cjs')
const {soleReader}=require('../rig-preview/arm-audit.cjs')
const rig=require('../../../../assets/rigs/spartan/rig.json')
const idle=require('../../../../assets/rigs/spartan_idle.json')
const base=Buffer.from(idle.frames,'base64').subarray(0,24*rig.bones)
const sole=soleReader(rig,path.resolve(__dirname,'../../../../assets/rigs/spartan'),2)
const add=([x,y],[u,v])=>[x+u,y+v], sub=([x,y],[u,v])=>[x-u,y-v]
const ray=(d,l)=>[Math.cos(d*Math.PI/180)*l,Math.sin(d*Math.PI/180)*l]
const turn=([x,y],d)=>add(ray(d,x),ray(d+90,y))
const lerp=(a,b,t)=>a+(b-a)*t
const mix=(a,b,t)=>a.map((p,i)=>lerp(p,b[i],t))
const delta=(a,b)=>((b-a+540)%360)-180
const ease=x=>x*x*(3-2*x)
const scale=1.2,blade=Math.hypot(87,29)*scale,spacing=13
// Time, pelvis, chest, head, vector from near shoulder to sword, blade angle.
// +Y down. The sword's angle is unwrapped, independent of the wrist angles.
const keys=[
 [  0, 0,-64,  0, 0, 47, 36, -22],
 [ 14, 0,-60,  3, 1, 47, 36, -22],
 [ 23, 0,-59,  2, 0, 64,  6, -47],
 [ 32,-2,-59, -2,-5, 55,-42, -73],
 [ 42,-3,-59, -7,-9, 48,-55, -84],
 [ 52,-3,-59, -8,-9, 45,-60, -90],
 [ 65,-2,-58, -7,-7, 41,-62, -96],
 [ 70, 2,-56, -3,-3, 31,-66,-119],
 [ 74, 5,-54,  2, 0, 14,-68,-151],
 [ 75, 6,-54,  4, 1, 20,-66,-147],
 [ 77, 9,-53, 11, 5, 48,-49,-104],
 [ 79,12,-52, 16, 9, 68,-17, -35],
 [ 80,13,-51, 18,10, 70, -8,   0],
 [ 82,15,-48, 23,12, 65, 20,  21],
 [ 87,16,-47, 26,15, 60, 40,  23],
 [ 92,16,-48, 24,14, 61, 39,  23],
 [115,15,-48, 23,13, 62, 38,  22],
 [144,14,-49, 22,11, 63, 37,  21],
 [164, 8,-53, 15, 8, 57, 35,  16],
 [180, 3,-56,  8, 4, 51, 31,   1],
 [198, 0,-60,  3, 1, 47, 36, -22],
 [216, 0,-64,  0, 0, 47, 36, -22]
]
// Monotone cubic keys keep the blade moving through the horizontal release.
function values(t){
  const i=keys.findLastIndex(k=>k[0]<=t),p=keys[i],q=keys[i+1]
  if(t===p[0])return p.slice(1)
  const dt=q[0]-p[0],x=(t-p[0])/dt
  function slope(k,j){
    if(k===0||k===keys.length-1)return 0
    const a=keys[k-1],b=keys[k],c=keys[k+1]
    const u=(b[j]-a[j])/(b[0]-a[0]),v=(c[j]-b[j])/(c[0]-b[0])
    return u*v>0?2*u*v/(u+v):0
  }
  return p.map((v,j)=>lerp(v,q[j],ease(x))+dt*x*(1-x)*((1-x)*slope(i,j)-x*slope(i+1,j))).slice(1)
}
// Bind the mapped weapon hands. Parent/left and Parent/right paths alone do
// not identify either the anatomical arm or which hand owns the guard.
const chains={near:equippedArms.right,far:equippedArms.left,front:[42,44,137],rear:[37,39,138]}
function checkHands({near,far}){
  assert.deepEqual(near,[31,34,142],'Near arm must be the equipped right spear hand')
  assert.deepEqual(far,[25,28,141],'Far arm must be the equipped left shield hand')
  for(const [chain,prop,upperSlot,lowerSlot] of [[near,136,1,2],[far,143,7,9]]){
    assert.deepEqual(pt(chain[2]),pt(prop),'Idle palm does not match its original prop socket')
    assert(rig.parts[upperSlot].weights.flat().some(w=>w[0]===chain[0]))
    assert(rig.parts[lowerSlot].weights.flat().every(w=>w[0]===chain[1]))
  }
}
const dir=(a,b)=>angle(sub(b,a))
const chain=(ids,root,dest,branch)=>solve2(root,[span(ids[0],ids[1]),span(ids[1],ids[2])],dest,branch)
function arm(name,shoulder,goal,progress){
  const ids=chains[name]
  const solved=chain(ids,shoulder,goal,name==='near'?1:-1)
  if(progress===1)return solved
  // During equipment transfer the sword is hidden. Swing the two free arms
  // from their own neutral angles, keeping their original link lengths.
  const start=angles(ids.map(n=>pt(n)))
  const [a,b]=angles(solved).map((v,i)=>start[i]+delta(start[i],v)*progress)
  const elbow=add(shoulder,ray(a,span(ids[0],ids[1])))
  return [shoulder,elbow,add(elbow,ray(b,span(ids[1],ids[2])))]
}
// Never split a far elbow across the face. Draw the whole far chain before
// the helmet, the near chain after it, then the sword and terminal palms.
const order=[6,5,12,0,3,11,4,13,7,9,15,8,14,1,2,16]
function fit(t){
  const raw=Buffer.from(base)
  const [x,y,lean,head,dx,dy,pitch]=values(t),hip=[x,y]
  const torso=n=>add(hip,turn(sub(pt(n),pt(4)),lean))
  function move(n,to,a,...nodes){
    for(const id of [n,...nodes]){
      const basis=[0,8].flatMap(k=>turn([0,4].map(j=>base.readFloatLE(id*24+k+j)),a))
      const origin=add(to,turn(sub(pt(id),pt(n)),a))
      ;[...basis,...origin].forEach((v,j)=>raw.writeFloatLE(v,id*24+4*j))
    }
  }
  const at=n=>pt(n,raw)
  const blend=ease(Math.min(t/14,1,(216-t)/18))
  const held=blend===1
  const equipped=blend<.18
  move(4,hip,lean,139)
  move(5,torso(5),head,140)
  const grip=add(torso(31),[dx,dy])
  const near=arm('near',torso(31),grip,blend)
  const far=arm('far',torso(25),add(grip,ray(pitch,-spacing)),blend)
  function writeChain([u,v,w],[root,joint,end]){
    const [a,b]=[dir(root,joint)-dir(pt(u),pt(v)),dir(joint,end)-dir(pt(v),pt(w))]
    move(u,root,a,u-1)
    move(v,joint,b,v-1,w)
  }
  writeChain(chains.near,near)
  writeChain(chains.far,far)
  // Only idle-side transfer frames carry the original weapon pair. Both
  // props stay attached to their hands until they leave the draw list.
  if(equipped){
    move(136,near[2],-11*blend)
    move(143,far[2],lean)
  }
  // The original feet are part of the shin meshes. Fit the visible soles
  // rather than translating a floating ankle to the stage origin.
  const step=Math.min(1,Math.max(0,(t-12)/16),Math.max(0,(198-t)/18))
  const soles=[]
  for(const [name,slot,bend] of [['front',3,-1],['rear',5,1]]){
    const ids=chains[name],root=add(hip,sub(pt(ids[0]),pt(4)))
    const target=pt(ids[2])
    if(name==='rear')target[0]-=11*ease(step)
    const lift=name==='rear'?5*Math.sin(step*Math.PI):0
    const line=sole(base,slot,pt(ids[2]),16)-lift
    let bottom
    for(let n=0;n<6;n++){
      writeChain(ids,chain(ids,root,target,bend))
      bottom=sole(raw,slot,target,16)
      if(Math.abs(bottom-line)<=.5)break
      target[1]+=line-bottom
    }
    assert(Math.abs(bottom-line)<=.5,'Lost '+name+' sole at '+t)
    soles.push(bottom)
  }
  if(!blend)base.copy(raw)
  const hand=at(142),rearHand=at(141),tip=add(hand,ray(pitch,blade))
  const joints=Object.fromEntries(Object.entries(chains).map(([k,ids])=>[k,ids.map(at)]))
  if(equipped){
    joints.shield=at(143)
    const a=angle([raw.readFloatLE(136*24),raw.readFloatLE(136*24+4)])
    joints.spear=[-96,205].map(length=>add(at(136),ray(a,length)))
  }
  return {raw,order:equipped?idle.orders[0]:order,held,hand,rearHand,tip,pitch,soles,
    joints:{...joints,trunk:[at(140),mix(at(25),at(31),.5),at(4)]}}
}
function board(p){
  const lines=[],gold='#ffe093',ink='#121f2b'
  const xy=v=>v.map(n=>+n.toFixed(2)).join(',')
  const line=(a,b,color,w)=>lines.push('<path d="M'+xy(a)+'L'+xy(b)+'" stroke="'+color+'" stroke-width="'+w+'"/>')
  const dot=(p,r,c)=>lines.push('<circle cx="'+(+p[0].toFixed(2))+'" cy="'+(+p[1].toFixed(2))+'" r="'+r+'" fill="'+c+'" stroke="'+ink+'" stroke-width="1.6"/>')
  const chain=(points,c)=>{
    for(let i=1;i<points.length;i++){line(points[i-1],points[i],ink,8);line(points[i-1],points[i],c,4)}
    points.forEach(v=>dot(v,4,c))
  }
  const {trunk,shield,front,rear,far,near}=p.joints
  line([-142,0],[226,0],'#60778d',1)
  if(shield)dot(shield,36,'#445069')
  chain(rear,'#48d5da');chain(front,'#ff965b')
  chain(trunk,'#eff7ff')
  dot(trunk[0],31,'#3f586b')
  line(add(trunk[0],[9,-3]),add(trunk[0],[28,-3]),gold,3)
  chain(far,'#48d5da');chain(near,'#ff965b')
  if(p.joints.spear)line(...p.joints.spear,gold,4)
  if(p.held){
    const cross=add(p.hand,ray(p.pitch,7))
    line(add(p.hand,ray(p.pitch,-23)),p.tip,gold,5)
    line(add(cross,ray(p.pitch+90,15)),add(cross,ray(p.pitch-90,15)),gold,4)
    dot(p.hand,5,'#ff965b');dot(p.rearHand,5,'#48d5da')
  }
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-155 -339 395 363" fill="none" stroke-linecap="round">'+lines.join('')+'</svg>'
}
function describe(t){
  if(t===0||t===216)return ['待机','使用装备待机原姿。']
  if(t<14||t>198)return ['换握',t<14?'收起长矛和盾，双手向握柄靠拢。':'松开剑柄，双臂回位后接回待机装备。']
  if(t<42)return ['举剑','双手叠握，前脚压实，后脚打开。']
  if(t<66)return ['高举蓄力','双臂高举，剑身逐渐竖直。']
  if(t<75)return ['前压收紧','双手不滑柄，重心前移，剑身向背后压。']
  if(t<80)return ['下劈','闪光遮挡原剑路，此段为固定臂长的设计补间。']
  if(t===80)return ['水平释放','剑柄前送，沿水平剑轴释放。']
  if(t<=144)return ['低位前压','前膝弯曲，剑尖压低，保留双手握距。']
  return ['收剑','从前压收回站姿，保持握柄至换回长矛。']
}

// Original camera coordinates, never 28_02 joints. The film is a montage;
// preserve the gaps and only use a trace on the exact drawing it came from.
const seconds=[21,22,23,24.5,27,31,36,38.5,40,41.25,64,69,72,75,76.25,76.8,77.3,78.25,79,80,81,83,84,85,85.5,86,86.5,87,87.25,87.5,87.75,88,88.25,88.5,88.75,89,89.25,89.5,89.75,90,90.5,91,91.5,92,93,94,95,96,97,98,99,100,101,101.5]
// The source clock includes cuts. Named beats drive both the reference sample
// and the event buttons, while the fight keeps its own contact clock.
const cues=[
  [0,21],[14,23,'换握','双手锁柄，长矛与背盾已收起。'],[22,24.5],[28,31],
  [32,36,'汇光','夜景中细金点向上聚拢，保留竞技场日照。'],
  [40,38.5,'立刃','白金剑身，刃侧留金线。'],[42,41.25],[43,64],[50,75],
  [54,76.8,'卷流','金流卷上剑身，脚下压力波向外扩。'],[56,78.25],[60,80],[65,83],
  [71,85,'握紧','前脚压实，双手不换位。'],[75,87.25],
  [78,88.5,'下劈','亮刃跟随剑尖转向。'],
  [80,88.75,'放出','挥击区域亮起，剑气尚未触敌。'],
  [84,89.5,'破空','白芯与金色外层沿挥击方向推进。'],[88,90],
  [92,90.5,'命中','命中由实战判定，原片是施放端视角。'],
  [95,91,'冲开','尖点向外张开，碎边之间留暗部。'],
  [97,91.5,'闪白','原片白场切镜，实机保留战斗界面。'],[103,92,'炸开','白场落下，锐角碎片沿冲击边缘飞散。'],[107,93],
  [114,94,'分浪','原片两侧烟浪翻开，竞技场光柱随主爆炸退光。'],[120,95],[124,96],[131,98],[136,99],
  [144,100,'余烟','冷灰烟浪，边缘残留暖光。'],[165,101.5],[216,101.5]
]
// Each line is [colour, x, y, ...]. A chain ending at a crop boundary is
// deliberately partial. No invented elbow, tip or grip in a blown-out area.
const film={
  2:[['sword',558,28,558,449],['near',436,619,407,474,542,268,565,246],['far',685,625,667,500,596,388,566,359]],
  3:[['near',345,413,155,81,176,6],['far',768,422,871,97,838,7]],
  17:[['near',477,10,482,338,338,397],['far',748,5,953,241,1006,484]],
  21:[['sword',560,188,553,476],['near',170,614,407,364,515,244],['far',759,624,640,544,546,496]],
  22:[['sword',551,158,544,325],['near',143,617,359,407,453,257],['far',763,623,637,457,541,366]],
  23:[['sword',557,100,548,269],['near',124,611,364,342,457,175],['far',756,610,668,422,541,290]]
}
const side={
  159:[['body',179,98,186,128,194,160],['near',186,132,170,160,148,171],['sword',151,172,118,157,7,103]],
  161:[['body',166,98,165,113,173,136],['near',170,114,167,130,144,141],['sword',147,139,126,128,67,91]],
  162:[['body',153,98,153,106,159,124],['near',155,109,154,121,134,120],['sword',140,121,125,109,88,77]],
  163:[['body',151,97,150,104,157,121],['near',154,107,149,116,132,110],['sword',134,113,127,100,102,57]],
  164:[['body',150,96,151,106,155,119],['near',152,107,139,110,140,95],['sword',138,98,145,82,162,44]],
  165:[['body',150,93,153,102,155,116],['near',154,103,140,101,142,88],['sword',141,89,157,77,193,53]],
  174:[['body',152,94,156,102,157,115],['near',155,102,145,94,150,84],['sword',148,85,164,79,204,64],
    ['near',139,137,128,150],['far',168,137,177,149]],
  185:[['body',152,93,155,102,157,113],['near',155,102,145,94,150,84],['sword',148,85,164,79,199,66],
    ['near',139,135,130,145],['far',169,135,176,145]],
  195:[['body',151,95,155,103,156,113],['near',155,101,144,94,149,86],['sword',148,86,158,80,188,65],
    ['near',137,131,133,140],['far',170,132,174,139]],
  218:[['body',160,65,156,83,150,116],['near',161,87,133,69,135,46]],
  230:[['body',161,65,155,84,145,119],['near',160,88,132,70,133,47]],
  238:[['body',166,65,157,104,140,151],['near',163,107,117,78,120,44]],
  241:[['body',167,75,148,126,128,172],['near',147,128,80,91,85,34]],
  246:[['body',170,95,256,55,300,31]],
  263:[['body',233,107,262,144,295,131],['near',249,147,225,176]],
  264:[['body',262,130,275,150,301,141],['near',267,150,253,159]],
  272:[['body',282,145,286,152,298,149],['near',284,151,279,157]],
  280:[['body',282,145,286,152,297,150],['near',285,151,279,157]]
}
const sideKeys=[[0,159],[14,161],[22,162],[26,163],[31,164],[36,165],[42,174],[56,185],
  [63,195],[67,218],[70,230],[74,238],[76,241],[78,246],[80,263],[82,264],[92,272],[144,280]]
function trace(t){
  const index=cues.findLastIndex(([k])=>k<=t),[a,b]=cues[index],[c,d]=cues[index+1]||[a+1,b]
  const wanted=lerp(b,d,(t-a)/(c-a))
  const sourceTime=seconds.reduce((x,y)=>Math.abs(x-wanted)<=Math.abs(y-wanted)?x:y)
  const id=seconds.indexOf(sourceTime),main=!!film[id],sideId=sideKeys.findLast(([k])=>k<=t)[1]
  const marks=main?film[id]:side[sideId],w=main?1124:320,h=main?632:180
  const traceSource=main?'bilibili':'side'
  const traceFile=main?String(id).padStart(3,'0')+'.jpg':'fgo-'+sideId+'.webp'
  const traceNote=main?(id===17?'前脚着地，后跟离地，画外省略。':id===3?'手和剑尖在画外，只描上举的双臂。':'双手叠握，画外与过曝处省略。'):
    t>144?'侧面末帧定格，收剑为游戏补间。':t>=78?'侧面可见前压，强光遮挡剑和握点。':
    t>=67?'侧面上举，过曝处只描能看清的肘部和躯干。':'侧面参考朝左，保留原方向。遮挡的远臂和膝部省略。'
  const colors={near:'#ff965b',far:'#48d5da',body:'#eef7ff',sword:'#ffe38b'}
  const width=main?6:1.5
  let ink=''
  for(const [name,...coords] of marks){
    const d='M'+coords.join(' ')
    ink+='<path d="'+d+'" stroke="#121f2b" stroke-width="'+width*1.95+'"/><path d="'+d+'" stroke="'+colors[name]+'" stroke-width="'+width+'"/>'
    for(let j=0;j<coords.length;j+=2)ink+='<circle cx="'+coords[j]+'" cy="'+coords[j+1]+'" r="'+width*1.45+'" fill="'+colors[name]+'" stroke="#121f2b" stroke-width="'+width*.56+'"/>'
  }
  const traceSvg='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '+w+' '+h+'" fill="none" stroke-linecap="round" stroke-linejoin="round">'+ink+'</svg>'
  return {sourceTime,traceSource,traceFile,traceSvg,traceNote}
}
function bake(){
  checkHands(chains)
  const rows=Array.from({length:217},(_,i)=>{
    try{return fit(i)}catch(e){e.message='F'+i+' '+e.message;throw e}
  })
  const clip={source:'040 · BV1RA411x7AE + sun-reference/fgo-159..280 · 28_02',rig:rig.rig,
    seconds:3.6,fps:60,contact:80,loop:false,orders:rows.map(p=>p.order),
    frames:Buffer.concat(rows.map(p=>p.raw)).toString('base64'),hands:rows.map(p=>p.hand),
    rear_hands:rows.map(p=>p.rearHand),tips:rows.map(p=>p.tip),sword_scale:scale,
    sword_cels:rows.map(p=>p.held?'sword-strike':'idle')}
  const events=cues.filter(c=>c[2]).map(([tick,time,label,note])=>({tick,time,label,note}))
  const study={fps:60,events,frames:rows.map((p,tick)=>{
    const [phase,note]=describe(tick)
    return {tick,phase,note,rigSvg:board(p),joints:p.joints,tip:p.held?p.tip:null,soles:p.soles,...trace(tick)}
  })}
  return {rows,clip,study}
}
if(require.main===module){
  const {clip,study}=bake()
  for(const [file,data] of [['../../../../assets/rigs/spartan_sunlight_arc.json',clip],['pose-study.json',study]]){
    const out=path.join(__dirname,file),encoded=JSON.stringify(data)+'\n'
    if(process.argv.includes('--check'))assert(fs.readFileSync(out,'utf8').replaceAll('\r\n','\n')===encoded,'Stale '+file)
    else fs.writeFileSync(out,encoded)
  }
  console.log('040 · 217 poses, 60 Hz · fixed dual grips')
}
module.exports={bake,fit,blade,spacing,checkHands}
