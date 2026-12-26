const $=id=>document.getElementById(id)
const board=window.POSE_BOARD
const orange='#ff9058',blue='#57cdee',white='#e0e9ef',gold='#ffda76',dark='#0a1520'
const fmt=id=>'F'+String(id).padStart(3,'0')
const pct=x=>(x*100).toFixed(1)+'%'
const sub=([x,y],[u,v])=>[x-u,y-v]
const line=(p,q,color,width,dash='')=>'<path d="M'+p+'L'+q+'" stroke="'+color+'" stroke-width="'+width+'" stroke-dasharray="'+dash+'"/>'
const dot=(p,r,c,edge=dark,w=1.5)=>'<circle cx="'+p[0]+'" cy="'+p[1]+'" r="'+r+'" fill="'+c+'" stroke="'+edge+'" stroke-width="'+w+'"/>'
const group=(p,deg,html)=>'<g transform="translate('+p+') rotate('+deg+')">'+html+'</g>'
function chain(points,color,w,guess=false,hand=true){
 let html=''
 for(let n=1;n<points.length;n++){
   const a=points[n-1],b=points[n],dash=guess?'5 4':''
   html+=line(a,b,dark,w+2,dash)+line(a,b,color,w,dash)
 }
 points.forEach((q,i)=>{
   if(hand||i!==points.length-1)html+=dot(q,w*.56+1,guess?dark:color,guess?color:dark,1.6)
 })
 return html
}
function shaft([tip,tail],wide){
 const a=Math.atan2(tip[1]-tail[1],tip[0]-tail[0])*180/Math.PI
 const blade=wide?'M0 0L-29 -9L-47 0L-29 9Z':'M0 0L-21 -5L-31 0L-21 5Z'
 const start=tip.map((v,i)=>v+(tail[i]-v)*(wide?29:21)/Math.hypot(...sub(tip,tail)))
 return line(start,tail,dark,wide?9.5:5)+line(start,tail,gold,wide?7.5:2.7)+
   group(tip,a,'<path d="'+blade+'" fill="'+gold+'" stroke="'+dark+'" stroke-width="1.6"/>')
}
function trace(src){
 const [head,neck,hip]=src.trunk
 return '<g stroke-linecap="round" fill="none">'+
 group(src.shield,0,'<ellipse rx="29" ry="36" stroke="#d7d4f0" stroke-width="1.7" stroke-dasharray="4 4"/>')+
 chain(src.far,blue,2.5,true)+chain(src.rear,'#91bfda',2.6,src.legsEstimated)+
 chain(src.front,white,2.7)+chain([hip,neck,head],white,2.8)+dot(head,11,'none',white,1.8)+
 line(src.far[0],src.near[0],white,2,'3 3')+chain(src.near,orange,3,src.nearEstimated,false)+
 shaft(src.spear,false)+dot(src.near[2],4.7,orange,'#fff3dc',1.3)+'</g>'
}
function figure(p,showGround=true){
 const [head,neck,hip]=p.trunk
 const arm=(nodes,color,part)=>{
   const [s,e,w]=nodes
   const a=Math.atan2(e[1]-w[1],e[0]-w[0])*180/Math.PI
   const cuff=group(w,a,'<path d="M4 -7H22V7H4Z" fill="'+color+'" stroke="'+dark+'" stroke-width="1.6"/><path d="M8 -6V6M18 -6V6" stroke="'+dark+'" stroke-width="1.2"/>')
   return (part==='forearm'?'':chain([s,e],color,8))+
     (part==='upper'?'':chain([e,w],color,8,false,false)+cuff)
 }
 const shapes={
   shield:group(p.shield,0,'<ellipse rx="38" ry="45" fill="#263545" stroke="#758ea6" stroke-width="2"/><ellipse rx="31" ry="38" stroke="#516980" stroke-width="1.6"/>'+dot([0,0],3,'#7590a9')),
   far:arm(p.far,blue)+dot(p.far[2],5,blue),
   body:chain(p.rear,'#7397ad',6.6)+chain(p.front,white,7.5)+chain([hip,neck,head],white,8)+
     line(hip,p.front[0],white,5)+line(hip,p.rear[0],white,5)+line(p.far[0],p.near[0],white,5),
   head:group(head,p.headTurn,
     '<path d="M-74 -32Q-57 -34 -45 -52Q-25 -76 7 -61Q22 -55 25 -39L-5 -35Q-37 -22 -49 -19Q-65 -17 -74 -32Z" fill="#664353" fill-opacity=".55" stroke="#dc8291" stroke-width="1.5" stroke-dasharray="4 3"/>'+
     dot([0,0],32.4,'#233646',white,2)+
     '<path d="M-35 10Q-45 -32 -12 -40Q19 -49 42 -15L30 -12Q1 -28 -23 -7L-20 20Z" fill="#404b54" stroke="#c7d1d7" stroke-width="2"/>'+
     line([17,-6],[30,-6],white,2.8)),
   upper:arm(p.near,orange,'upper'),forearm:arm(p.near,orange,'forearm'),
   near:arm(p.near,orange),shaft:shaft(p.spear,true),
   fist:dot(p.near[2],5,orange,'#fff4d7',1.6)
 }
 const ground=p.air||!showGround?'':line([-190,-5],[190,-5],'#758fa3',1.5,'5 5')
 const xray=$('xray').checked?'<g opacity=".85">'+chain(p.far,blue,2,true)+chain(p.near,orange,2,true)+'</g>':''
 return '<g fill="none" transform="scale(-1 1)" stroke-linecap="round" stroke-linejoin="round">'+ground+p.layers.map(name=>shapes[name]).join('')+xray+'</g>'
}
const events=[
 [20,'起势','原片向左助跑，后脚悬空，背盾，近臂持矛。','改成原地蓄力，双脚提前落稳。保留背盾和持矛方向。'],
 [28,'蹬地','屈膝压低，矛尖向前下方，脚底仍接地。','双踝固定在原地，近侧右手握杆，远侧左手离杆。'],
 [31,'离地','双脚离地，前后腿短暂接近。','离地后双脚分开，竖直位移和骨架姿势共用同一拍。'],
 [36,'下探','握矛手在腰侧，矛尖下探。','按原片杆角下探，空手和握拳分开。'],
 [43,'提矛','杆身横过胸前，远手与刃部在投影中交叠。','远臂留在后方，握点附近才由拳头遮杆。'],
 [48,'展臂','杆身在胸前连续可见。近肘受遮挡，虚线连接到可见握拳。','右臂和护腕在杆后，只有拳端在杆前。可选「握点」放大检查杆身。'],
 [53,'过脸','矛从脸前掠过，肘弯曲，握点上移。','保留短暂的过脸过程。盔缨虚线表示轮廓范围。'],
 [59,'过盔','矛杆越过头顶，远臂向前展开。','为较大的头盔抬高肘腕，保留原骨长。杆线越过硬盔，红缨在杆后，投影仍有交叠。'],
 [76,'下落','持矛臂举高，两腿逐步放开。','维持盔顶间隙和左右臂分工。红缨在杆后。'],
 [81,'初触地','前脚先接触，后脚仍抬起，矛尖高于握点。','保留这次急换姿，不跨触地帧做平滑。'],
 [82,'收肘','近肘回收，矛斜过面前。后足局部被灰尘挡住。','保持屈肘，后脚逐步回到支撑位置。原片远手是否接触杆身无法确认。'],
 [84,'双支撑','双腿收拢，后脚有尘遮挡，矛尾接近地面。','原地跳保留站距，后脚尖在这一拍落稳，两膝朝前。'],
 [86,'压矛','矛尖转向前下方，近臂斜垂。','保持屈肘，髋部继续下沉，后膝靠近地面。'],
 [88,'卸力','近手在膝旁压矛，后小腿近水平。','右腕保持在肩下附近，后脚尖支撑。虚线是适配稿的足底线。'],
 [91,'起身','矛尖开始抬起，原片角色继续跑。','从这一拍起改为原地起身，后脚尖不滑，脚跟逐步落下。'],
 [99,'收势','原片仍然背盾，后续进入跑步。','原地起身，保持背盾。']
]
const svg=(id,box,html)=>{
 const el=$(id)
 el.setAttribute('viewBox',box.join(' '))
 el.innerHTML=html
}
const detailBox=(p,source,focus)=>{
 const feet=p.front[2].map((v,j)=>(v+p.rear[2][j])/2)
 const pt=focus==='helmet'?p.trunk[0]:focus==='feet'?feet:p.near[2]
 const [x,y]=pt,ratio=source ? .67 : 1,w=(focus==='feet'?238:focus==='helmet'?214:146)*ratio,h=w/3.5
 return [(source?x:-x)-w/2,y-h/2-(focus==='helmet'?32*ratio:0),w,h]
}
let mode='none',idx=0,replay,panel
// Keep the compressed sources available when scrubbing backwards. The local
// preview server disables HTTP caching. SVG and the original use one blob.
const references=board.map(({src})=>'../reference/'+src.id+'.webp')
const referenceReady=Promise.all(references.map(async (url,i)=>{
 const response=await fetch(url)
 if(!response.ok)throw Error('缺少原片 '+fmt(board[i].src.id))
 references[i]=URL.createObjectURL(await response.blob())
}))
// Warm a short window without keeping all 84 full-size images decoded.
const warm=new Map()
function preload(i){
 for(const k of warm.keys())if(k<i||k>i+6)warm.delete(k)
 for(let k=i;k<Math.min(i+7,board.length);k++)if(!warm.has(k)){
   const img=new Image()
   img.src=references[k]
   warm.set(k,img)
 }
}
const buttons=events.map(([id,label])=>{
 const b=document.createElement('button')
 b.textContent=label+' '+id
 b.onclick=()=>replay?.seek(id-20)
 $('events').append(b)
 return b
})
function selectFocus(key){
 mode=key
 document.querySelector('main').classList.toggle('hide',key==='none')
 for(const btn of document.querySelectorAll('.tabs button'))btn.setAttribute('aria-pressed',btn.id===key)
 show(idx)
}
function show(i){
 idx=i
 const {src,old,now,metrics:m,prior}=board[i]
 const id=src.id,location=references[i]
 const focus=mode!=='auto'?mode:id>=81||id<=31?'feet':id>=55?'helmet':'hand'
 preload(i)
 const pic='<image href="'+location+'" width="1920" height="1080"/>'
 const follow=$('view').value==='close'
 const box=follow?src.window:[0,0,1920,1080]
 // Preserve original image coordinates. The trace uses a single stationary
 // window around all observed landmarks so the actual flight stays readable.
 const traceBox=follow?box:[827,132,440,600]
 const bare=pic,lined='<g opacity=".50">'+pic+'</g>'+trace(src)
 svg('raw',box,bare);svg('trace',traceBox,lined)
 const bx=follow?[-237,-295,440,355]:[-237,-563,440,599]
 const action=window.SPARTAN_JUMP
 const lift=action.height[i]*action.modelPerHeight
 const onStage=html=>follow?html:
   '<g fill="none">'+line([-211,-5],[183,-5],'#758fa3',1.8,'5 5')+
   '<g transform="translate(0 '+(-lift)+')">'+html+'</g></g>'
 const oldFig=$('past').hidden?'':figure(old),nowFig=figure(now,follow)
 if(oldFig){
   svg('old',[-237,-295,440,355],oldFig)
   svg('oldDetail',detailBox(old,false,'hand'),oldFig)
 }
 svg('now',bx,onStage(nowFig))
 if(focus!=='none'){
   const cut=detailBox(src,true,focus)
   svg('rawDetail',cut,bare);svg('traceDetail',cut,lined)
   svg('nowDetail',detailBox(now,false,focus),nowFig)
 }
 $('full').src=location
 $('fullLink').href='../reference/'+id+'.webp'
 $('frameId').textContent=fmt(id)
 $('stamp').textContent='04:'+(9.366033+id*1001/60000).toFixed(3).padStart(6,'0')
 $('exposure').textContent=id===src.key?'本帧标注':'沿用 '+fmt(src.key)
 $('rawInfo').textContent=follow?'PS5 · 跟随近景':'PS5 · 完整画幅'
 $('refInfo').textContent='握点约 '+pct(m.sourceRatio)
 const info=q=>'握点 '+pct(q.ratio)+' · '+(id>=59&&id<=80?'硬盔余量 '+q.crownGap.toFixed(1):'挡杆 '+q.hidden)
 $('oldInfo').textContent=info(prior)
 $('nowInfo').textContent='握点 '+pct(m.ratio)+' · '+(now.air?'腾空':id>=81&&id<84?'单脚':'双脚')
 const event=events.findLastIndex(e=>id>=e[0])
 const facing=$('mirror').checked?1:-1,fx=$('fx').checked
 if(panel&&!$('arena').hidden){
   panel.show(i,{view:$('view').value,facing,fx,bones:$('bones').checked},focus==='none'?null:detailBox(now,false,focus))
   $('phase').textContent=fmt(id)+' · '+events[event][1]
   $('state').textContent=!fx?'落地尘已关':id<81?'背盾 · 右手持矛':id<84?'前脚触地':id<=100?'落尘扩散':'落尘消散'
   $('side').textContent=facing===-1?'与原片同向':'镜像 · 向右'
 }
 buttons.forEach((b,j)=>b.setAttribute('aria-pressed',String(j===event)))
 $('seen').textContent=events[event][2]
 $('choice').textContent=events[event][3]
 const angles=m.headingError.map(x=>x.toFixed(1)+'°')
 $('values').textContent='适配稿 '+info(m)+'。上臂、前臂相对描线方向差 '+angles.join(' / ')+'，矛角差 '+m.pitchError.toFixed(1)+'°。'+
   (now.air?'':'矛两端距足底线最小 '+Math.min(m.tipGap,m.buttGap).toFixed(1)+'。')+
   '挡杆和硬盔余量为适配稿估计值，单位为模型单位，硬盔不含盔缨。'
}
for(const btn of document.querySelectorAll('.tabs button'))btn.onclick=()=>selectFocus(btn.id)
$('xray').onchange=()=>show(idx)
for(const id of ['mirror','view','fx','bones'])$(id).onchange=()=>show(idx)

$('history').onclick=()=>{
 const old=$('past').hidden
 $('past').hidden=!old
 $('history').setAttribute('aria-expanded',String(old))
 $('history').textContent=old?'收起已撤回骨架':'查看已撤回骨架'
 show(idx)
}
mountComparison()
playBattle('spartan',board.length,show,referenceReady).then(player=>{replay=player})
selectFocus('none')
makeStagePanel(window.SPARTAN_JUMP,board,$('stage'),$('sampleDetail')).then(result=>{
 panel=result
 $('status').textContent='实机按回合时间轴逐拍采集。下方网页参考保留原朝向，换盾期间参考定格。'
 show(idx)
 $('stage').dataset.ready='true'
}).catch(error=>{
 $('status').textContent='舞台载入失败，请检查资源。'+error.message
 throw error
})
