const rig=RIGDATA, base=rig.bind, starts=[0,7,13,20,27,33], storeKey='guard05:2d:wrap18'
const add=([x,y],[a,b])=>[x+a,y+b],sub=([x,y],[a,b])=>[x-a,y-b],mul=([x,y],v)=>[x*v,y*v],mag=a=>Math.hypot(...a),unit=a=>mul(a,1/(mag(a)||1)),perp=([x,y])=>[-y,x],mid=(a,b,t=.5)=>add(a,mul(sub(b,a),t)),angle=a=>Math.atan2(a[1],a[0]),rad=Math.PI/180
const origin=m=>m.slice(4),pt=i=>origin(base[i]),map=(m,[x,y])=>[m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5]]
function turn(r,p,q){let x=Math.cos(r),y=Math.sin(r);return [x,y,-y,x,q[0]-x*p[0]+y*p[1],q[1]-y*p[0]-x*p[1]]}
const product=(a,b)=>Array.from(new DOMMatrix(a).multiply(new DOMMatrix(b)).toFloat64Array()).filter((_,i)=>[0,1,4,5,12,13].includes(i))
function chain(a,b,flip=1){let v=sub(b,a);return new DOMMatrix([...v,...mul(perp(unit(v)),flip),...a])}
function fit(a,b,c,d,flip=1){let m=chain(c,d,flip).multiply(chain(a,b).inverse());return [m.a,m.b,m.c,m.d,m.e,m.f]}
function solve(p){
 let m=base.slice(),hip=p.slice(0,2),torso=turn(p[2]*rad,pt(5),hip)
 function move(t,...ids){for(let i of ids)m[i]=product(t,base[i])}
 move(torso,5,30,36,37,38)
 let center=map(m[30],[.44,-.55])
 m[30]=product(turn(p[19]*rad,center,center),m[30])
 let nodes={5:hip,30:center,neck:map(torso,[1,-161])}
 for(let j=0;j<2;j++){
  let u=23+4*j,k=u+2,a=134+j,off=3+4*j,root=add(pt(u),sub(hip,pt(5))),knee=p.slice(off,off+2),foot=p.slice(off+2,off+4)
  move(fit(pt(u),pt(k),root,knee),u)
  move(fit(pt(k),pt(a),knee,foot,j?1:-1),k,k-1)
  let f=base[135],sign=j?1:-1
  m[a]=product(turn(p[20+j]*rad,foot,foot),[sign*f[0],f[1],sign*f[2],f[3],...foot])
  nodes[u]=root;nodes[k]=knee;nodes[a]=foot;nodes['toe'+j]=map(m[a],[.66,-.30])
  u=7+9*j;k=u+3;off=11+4*j
  let shoulder=map(torso,pt(u)),elbow=p.slice(off,off+2),palm=p.slice(off+2,off+4)
  shoulder=add(shoulder,rig.shoulderShift[j])
  move(fit(pt(u),pt(k),shoulder,elbow),u,u-1,j?20:14)
  move(fit(pt(k),j?[49,-98]:[-31,-83],elbow,palm),k)
  nodes[u]=shoulder;nodes[k]=elbow;nodes['hand'+j]=palm
 }
 nodes.crown=add(center,[40*Math.sin((p[19]+p[2])*rad),-40*Math.cos((p[19]+p[2])*rad)])
 return {m,nodes}
}
// Render the actual indexed 05_03 atlas parts with their exported weights.
const surface=document.createElement('canvas');surface.width=800;surface.height=1000
const gl=surface.getContext('webgl',{alpha:true,antialias:true,preserveDrawingBuffer:true})
let ready=false
const hair=new Image();hair.src=rig.hair
const sheets=imgs(2,i=>'sheet_'+i+'.png')
const tex=[]
function setup(){
 if(!gl){status="WebGL 不可用，仅显示线稿";paint();return}
 const prog=gl.createProgram()
 function shader(type,src){let s=gl.createShader(type);gl.shaderSource(s,src);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(s));gl.attachShader(prog,s)}
 shader(gl.VERTEX_SHADER,'attribute vec4 v;varying vec2 uv;void main(){uv=v.zw;gl_Position=vec4(v.x/120.,-1.*(v.y+120.)/150.,0.,1.);}')
 shader(gl.FRAGMENT_SHADER,'precision highp float;varying vec2 uv;uniform sampler2D atlas;uniform bool hem;void main(){vec4 c=texture2D(atlas,uv);vec2 p=uv*1024.;/*GI_WRAP*/gl_FragColor=c;}')
 gl.linkProgram(prog);gl.useProgram(prog)
 gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer())
 const attr=gl.getAttribLocation(prog,'v');gl.enableVertexAttribArray(attr);gl.vertexAttribPointer(attr,4,gl.FLOAT,false,0,0)
 gl.enable(gl.BLEND);gl.blendFuncSeparate(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA,gl.ONE,gl.ONE_MINUS_SRC_ALPHA)
 for(let s of sheets){
  let t=gl.createTexture();tex.push(t);gl.bindTexture(gl.TEXTURE_2D,t)
  gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,s)
  for(let n of [gl.TEXTURE_MAG_FILTER,gl.TEXTURE_MIN_FILTER])gl.texParameteri(gl.TEXTURE_2D,n,gl.LINEAR)
 }
 const hem=gl.getUniformLocation(prog,'hem')
 setup.draw=(m,id)=>{
  const part=rig.parts[id]
  const coords=part.weights.map((ws,i)=>[...ws.reduce((res,[bone,x,y,w])=>{
   let point=map(m[bone],[x,y])
   return add(res,mul(point,w))
  },[0,0]),...part.uv[i]])
  const data=new Float32Array(part.indices.flatMap(i=>coords[i]))
  gl.bindTexture(gl.TEXTURE_2D,tex[part.sheet]);gl.uniform1i(hem,sheets[part.sheet].width===1024)
  gl.bufferData(gl.ARRAY_BUFFER,data,gl.STREAM_DRAW);gl.drawArrays(gl.TRIANGLES,0,data.length/4)
 }
 ready=true;paint()
}
Promise.all([...sheets,hair].map(i=>i.decode())).then(setup)
function seamPoint(m,config,key){
 const part=rig.parts[config.slot],im=sheets[part.sheet],uv=config[key].map((v,i)=>v/(i?im.height:im.width))
 const cross=([x,y],[u,v])=>x*v-y*u
 for(let i=0;i<part.indices.length;i+=3){
  const ids=part.indices.slice(i,i+3), [a,b,c]=ids.map(id=>part.uv[id]),u=sub(b,a),v=sub(c,a),q=sub(uv,a),det=cross(u,v)
  if(Math.abs(det)<1e-10)continue
  const x=cross(q,v)/det,y=cross(u,q)/det,f=[1-x-y,x,y]
  if(Math.min(...f)<-1e-5)continue
  return ids.reduce((pos,id,j)=>part.weights[id].reduce((r,[bone,s,t,w])=>add(r,mul(map(m[bone],[s,t]),w*f[j])),pos),[0,0])
 }
 throw Error('Seam outside host mesh')
}
function pants(m){
 const hip=mid(origin(m[23]),origin(m[27])),up=unit(m[5].slice(0,2))
 const ends=['left','right'].map(k=>seamPoint(m,rig.waist,k)),waist=mid(...ends),crotch=sub(hip,mul(up,11))
 const toward=(a,b,d)=>mid(a,b,Math.min(1,d/(mag(sub(b,a))||1)))
 function fill(pts,color='#db520f'){
  game.beginPath();game.moveTo(...pts[0]);for(const p of pts.slice(1))game.lineTo(...p)
  game.fillStyle=color;game.fill()
 }
 for(let j of [1,0]){
  const sign=j?-1:1,k=origin(m[j?29:25]),a=origin(m[134+j]),start=mid(waist,ends[j],.58),thigh=unit(sub(k,mid(start,crotch))),shin=unit(sub(a,k)),low=mul(perp(shin),sign),dir=unit(add(mul(perp(thigh),sign),low)),cuff=toward(a,k,Math.min(19,mag(sub(k,a))*.38)),outer=add(k,mul(dir,8)),inner=sub(k,mul(dir,8)),bottom=add(cuff,mul(low,7.5)),inside=sub(cuff,mul(low,7.5))
  // Same ankle-local shoe and shin-local boot as DuelBody._boot.
  const ankle=m[134+j],x=unit(ankle.slice(0,2)),y=mul(unit(ankle.slice(2,4)),-1)
  const at=(u,v)=>add(a,add(mul(x,u),mul(y,v))),ink='#09070b',blue='#172d75'
  const stroke=(pts,color,width)=>{
   game.beginPath();game.moveTo(...pts[0]);for(const q of pts.slice(1))game.lineTo(...q)
   game.strokeStyle=color;game.lineWidth=width;game.stroke()
  }
  const top=toward(a,k,Math.min(22,mag(sub(k,a))*.43)),tie=toward(a,k,4),band=d=>[add(tie,mul(perp(shin),d)),sub(tie,mul(perp(shin),d))]
  stroke([a,top],ink,15);stroke([a,top],blue,10);stroke([a,top],'#34539c',2)
  const shoe=[[-6,-2],[5,-2],[8,1],[15,2],[18,5],[18,9],[-5,9],[-6,6],[-6,-2]].map(v=>at(...v))
  fill(shoe,blue);stroke([at(-5,7),at(18,7)],'#ed4120',2.8);stroke(shoe,ink,2.2)
  stroke(band(7),ink,5);stroke(band(6),'#ffb52b',2.8)
  const edge=[start,toward(outer,start,10),mid(outer,mid(start,bottom),.06),toward(outer,bottom,8),bottom,inside,toward(inner,inside,3),mid(inner,crotch,.14),crotch]
  const gather=add(mid(bottom,edge[3],.27),mul(low,1.5)),fold=sub(mid(inside,edge[6],.24),mul(low,1.2))
  fill([...edge,waist],'#ff771b')
  fill([crotch,edge[7],mid(edge[7],edge[2],.31)])
  fill([edge[6],inside,mid(inside,bottom,.34)])
  fill([edge[2],edge[3],mid(edge[7],edge[1],.45)])
  fill([start,mid(start,waist,.35),mid(start,edge[7],.55)])
  fill([bottom,gather,edge[3]],'#ff771b')
  fill([inside,fold,edge[6]])
  fill([fold,inside,bottom,mid(gather,bottom,.48),mid(inside,gather)])
  edge.splice(6,0,fold);edge.splice(4,0,gather)
  game.beginPath();game.moveTo(...start);for(const p of edge.slice(1))game.lineTo(...p)
  game.lineWidth=2.8;game.strokeStyle='#0b090e';game.stroke()
 }
}
function skin(m){
 game.setTransform(1,0,0,1,0,0);game.clearRect(0,0,800,1000)
 function flush(){game.drawImage(surface,0,0);gl.clear(gl.COLOR_BUFFER_BIT)}
 gl.clear(gl.COLOR_BUFFER_BIT)
 for(let id of rig.order){
  setup.draw(m,id)
  if(id===5||id===9){
   flush();game.save();game.setTransform(10/3,0,0,10/3,400,900)
   if(id===5)pants(m)
   else{game.translate(...map(m[30],[.44,-.55]));game.rotate(angle(m[30]));game.drawImage(hair,-75,-75,145,102)}
   game.restore()
  }
 }
 flush()
}
const defs={
 '5':['骨盆',0],'7':['左肩',2],'16':['右肩',2],'10':['左肘',11],'19':['右肘',15],
 hand0:['左手',13],hand1:['右手',17],'25':['左膝',3],'29':['右膝',7],'134':['左踝',5],'135':['右踝',9],
 toe0:['左脚尖',20],toe1:['右脚尖',21],neck:['脊柱',2],'30':['头部',2],crown:['头部转角',19]
}
const labels={neck:'',hand0:'末端',hand1:'末端',toe0:'',toe1:'',crown:''}
const canvas=$('edit'),picker=$('bones'),historyBack=[],historyForward=[]
for(let [id,[name]] of Object.entries(defs))picker.add(new Option(name+' '+(labels[id]??'#'+id),id))
let selected='10',drag=null,latest,zoom=false
picker.value=selected
const clean=keys.slice(0,-1).map(([i,p])=>[i,[...p,...Array(22-p.length).fill(0)]])
let frames=structuredClone(clean)
function validate(data){
 if(data.rig!=='05_03_PF'||data.duration!==.66||!Array.isArray(data.keys)||data.keys.length>40||!starts.every(k=>data.keys.some(([n])=>n===k)))throw Error('需要 05_03 待机文件')
 for(let [j,[n,p]] of data.keys.entries()){
  if(!Number.isInteger(n)||n<0||n>39||(j&&n<=data.keys[j-1][0])||![22,24].includes(p.length)||!p.every(x=>Number.isFinite(x)&&Math.abs(x)<500))throw Error('关键帧数据无效')
 }
 return data.keys.map(([i,p])=>[i,p.slice(0,22)])
}
try{
 const raw=localStorage.getItem(storeKey)
 if(raw)frames=validate(JSON.parse(raw))
 const prior=localStorage.getItem('guard05:2d:trace6')||localStorage.getItem('guard05:2d:elbow5')||localStorage.getItem('guard05:2d:stock4')||localStorage.getItem('guard05:2d:v3')
 if(prior){
  const oldButton=document.createElement('button')
  oldButton.textContent='载入旧稿姿态'
  oldButton.onclick=()=>{const old=validate(JSON.parse(prior));checkpoint();frames=old;persist()}
  $('tools').append(oldButton)
 }
}catch{}
const serialize=()=>JSON.stringify({rig:'05_03_PF',duration:.66,keys:frames})
let status=''
function persist(){try{localStorage.setItem(storeKey,serialize());status='本机已保存'}catch{status='未能保存，请导出'}paint()}
function checkpoint(){historyBack.push(structuredClone(frames));if(historyBack.length>80)historyBack.shift();historyForward.length=0}
function undo(a,b){if(!a.length)return;seek(Math.floor(pos));b.push(frames);frames=a.pop();persist()}
function getPose(i,list=frames){
 const j=list.findLastIndex(([n])=>n<=i),[a,p]=list[j],[b,q]=list[j+1]||[40,list[0][1]],u=(i-a)/(b-a)
 return p.map((v,k)=>v+(q[k]-v)*u*u*(3-2*u))
}
function insert(){
 let i=Math.floor(pos),p=getPose(i)
 frames=frames.filter(([n])=>n!==i);frames.push([i,p]);frames.sort((a,b)=>a[0]-b[0]);return p
}
function choose(id){picker.value=selected=id;paint()}
// Preserve each posed chain length. Use the initial bend throughout a drag.
function constrain(id,xy,p,n){
 const chain=[['7','10','hand0'],['16','19','hand1'],['23','25','134'],['27','29','135']].find(c=>c.slice(1).includes(id))
 if(!chain||!$(chain[2].startsWith('13')?'lock':'armLock').checked)return false
 const [root,joint,end]=chain,a=n[root],b=n[joint],c=n[end]
 const l=mag(sub(b,a)),r=mag(sub(c,b))
 if(Math.min(l,r)<.1)return false
 let bend,tip
 if(id===joint){
  const v=sub(xy,a)
  bend=add(a,mul(unit(mag(v)>.01?v:sub(b,a)),l))
  tip=add(bend,sub(c,b))
 }else{
  const v=sub(xy,a),D=Math.max(Math.abs(l-r)+.01,Math.min(l+r-.01,mag(v)))
  const dir=unit(mag(v)>.01?v:sub(c,a)),along=(D*D+l*l-r*r)/(2*D)
  const old=sub(c,a),arm=sub(b,a),sign=old[0]*arm[1]-old[1]*arm[0]<0?-1:1
  bend=add(add(a,mul(dir,along)),mul(perp(dir),sign*Math.sqrt(Math.max(0,l*l-along*along))))
  tip=add(a,mul(dir,D))
 }
 p.splice(defs[joint][1],4,...bend,...tip)
 return true
}
function change(id,xy){
 const p=insert(),n=solve(p).nodes,k=defs[id][1]
 if(constrain(id,xy,p,drag?.start||n)){paint();return}
 if([2,19,20,21].includes(k)){
  let pivot=k===2?n[5]:k===19?n[30]:n[k===20?134:135]
  let d=angle(sub(xy,pivot))-angle(sub(n[id],pivot))
  p[k]=Math.max(-85,Math.min(85,p[k]+Math.atan2(Math.sin(d),Math.cos(d))/rad))
 }else{
  p[k]=Math.max(-113,Math.min(113,xy[0]));p[k+1]=Math.max(-257,Math.min(8,xy[1]))
 }
 paint()
}
function drawRig(ctx,n,scale){
 ctx.save();ctx.setTransform(scale,0,0,scale,120*scale,270*scale);ctx.lineJoin='round';ctx.lineCap='round'
 const red='#b7392e',blue='#1166ae',dark='#282633'
 function stroke(c,...ids){
  ctx.beginPath();ctx.moveTo(...n[ids[0]]);for(let k of ids.slice(1))ctx.lineTo(...n[k])
  ctx.lineWidth=4;ctx.strokeStyle='#fff9';ctx.stroke();ctx.lineWidth=2;ctx.strokeStyle=c;ctx.stroke()
 }
 stroke(dark,5,'neck',30,'crown');stroke(dark,7,'neck',16)
 stroke(red,7,10,'hand0');stroke(blue,16,19,'hand1')
 stroke(red,5,23,25,134,'toe0');stroke(blue,5,27,29,135,'toe1')
 ctx.beginPath();ctx.arc(...n[30],39,0,Math.PI*2);ctx.strokeStyle=dark;ctx.stroke()
 for(let [id,[x,y]] of Object.entries(n)){
  if(id==='neck')continue
  const c=['7','10','hand0','23','25','134','toe0'].includes(id)?red:['16','19','hand1','27','29','135','toe1'].includes(id)?blue:dark
  ctx.beginPath();ctx.arc(x,y,id===selected?5:defs[id]?3.4:1.6,0,Math.PI*2)
  ctx.fillStyle=id===selected?'#ffb435':'white';ctx.fill();ctx.lineWidth=1.5;ctx.strokeStyle=c;ctx.stroke()
  if($('numbers').checked&&ctx===line&&/^\d+$/.test(id)){
   ctx.font='bold 10px system-ui';ctx.textAlign=(id==='27'?false:x<0)?'right':'left';ctx.fillStyle=c
   ctx.strokeStyle='#ede8dc';ctx.lineWidth=3
   const ax=x+((id==='27'?false:x<0)?-6:6),ay=y+(['134','135'].includes(id)?-6:id==='5'?15:id==='23'||id==='27'?-4:2)
   ctx.strokeText(id,ax,ay);ctx.fillText(id,ax,ay)
  }
 }
 ctx.restore()
}
function renderPose(i,idx){
 let p=getPose(i),{m,nodes}=solve(p),original=getPose(i,clean),dirty=p.some((v,k)=>Math.abs(v-original[k])>.0001)
 $('cloth').disabled=dirty
 latest=nodes
 if(dirty&&ready)skin(m)
 else if(poses[i].naturalWidth){game.setTransform(1,0,0,1,0,0);game.drawImage(poses[i],388,75,504,630,0,0,800,1000)}
 if($('layer').checked)drawRig(game,nodes,10/3)
 $('full').textContent=dirty?'实机基准':'实机原图'
 $('state').textContent=dirty?(ready?'编辑 · 蒙皮':'仅线稿已改'):($('cloth').checked?'龙珠舞装':'仅蒙皮')
 line.clearRect(0,0,600,750);drawRig(line,nodes,2.5)
 $('keybar').querySelectorAll('button').forEach((b,j)=>b.classList.toggle('active',j===idx))
 $('undo').disabled=!historyBack.length;$('redo').disabled=!historyForward.length
 let path=rig.paths[selected]||({hand0:'10 · 末端',hand1:'19 · 末端',crown:'30 · 旋转',toe0:'134 · 旋转',toe1:'135 · 旋转',neck:'5 · 旋转'})[selected]
 $('desc').textContent=defs[selected][0]+'  '+nodes[selected].map(x=>x.toFixed(1)).join(', ')+'   ·   '+path.split('/').slice(-2).join('/')+'   ·   '+(frames.some(([n])=>n===i)?'关键帧':'过渡帧')+'   '+status
}
function local(e){const r=canvas.getBoundingClientRect();return [(e.clientX-r.left)*240/r.width-120,(e.clientY-r.top)*300/r.height-270]}
canvas.onpointerdown=e=>{
 if(e.button!==0)return
 seek(Math.floor(pos));const xy=local(e),handle=k=>latest[k],id=Object.keys(defs).sort((a,b)=>mag(sub(handle(a),xy))-mag(sub(handle(b),xy)))[0]
 if(mag(sub(handle(id),xy))>12)return
 canvas.focus({preventScroll:true});canvas.setPointerCapture(e.pointerId);choose(id);drag={id,start:latest,delta:sub(latest[id],xy),moved:false}
}
canvas.onpointermove=e=>{if(!drag)return;if(!drag.moved){checkpoint();drag.moved=true}change(drag.id,add(local(e),drag.delta))}
canvas.onlostpointercapture=()=>{if(drag?.moved)persist();drag=null}
canvas.onkeydown=e=>{
 const dir={ArrowLeft:[-1,0],ArrowRight:[1,0],ArrowUp:[0,-1],ArrowDown:[0,1]}[e.key]
 if(!dir)return;e.preventDefault();e.stopPropagation();seek(Math.floor(pos));checkpoint()
 const k=defs[selected][1]
 if([2,19,20,21].includes(k)){let p=insert();p[k]=Math.max(-85,Math.min(85,p[k]+dir[0]+dir[1]))}
 else change(selected,add(latest[selected],dir));persist()
}
picker.onchange=()=>{choose(picker.value);canvas.focus({preventScroll:true})}
$('undo').onclick=()=>undo(historyBack,historyForward);$('redo').onclick=()=>undo(historyForward,historyBack)
$('reset').onclick=()=>{seek(Math.floor(pos));checkpoint();frames=frames.filter(([n])=>n!==pos);if(starts.includes(pos)){let p=insert();p.splice(0,p.length,...getPose(pos,clean))}persist()}
$('resetAll').onclick=()=>{seek(0);checkpoint();frames=structuredClone(clean);persist()}
$('zoom').onclick=()=>{zoom=!zoom;document.querySelector('main').style.gridTemplateColumns=zoom?'1fr 2fr 1fr':'';$('zoom').textContent=zoom?'缩小':'放大'}
$('layer').onchange=$('numbers').onchange=paint
starts.forEach((i,j)=>{let b=document.createElement('button');b.textContent='0'+(j+1);b.onclick=()=>seek(i);$('keybar').append(b)})
$('save').onclick=()=>{let a=document.createElement('a');a.download='martial-guard-05.json';a.href=URL.createObjectURL(new Blob([serialize()],{type:'application/json'}));a.click();setTimeout(()=>URL.revokeObjectURL(a.href),2000)}
$('read').onclick=()=>$('file').click()
$('file').onchange=async e=>{try{let f=validate(JSON.parse(await e.target.files[0].text()));checkpoint();frames=f;seek(0);persist()}catch(err){$('desc').textContent=err.message}e.target.value=''}

