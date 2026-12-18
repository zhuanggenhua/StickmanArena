const el=id=>document.getElementById(id);
const {rig,tracks,textures,meshes}=source;
const geometry=Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])]));
const part=(f,i)=>f.pieces.find(o=>o.part.node===i);
const avg=pts=>[0,1].map(i=>pts.reduce((sum,p)=>sum+p[i],0)/pts.length);
const angle=(a,b)=>Math.atan2(b[1]-a[1],b[0]-a[0]);
function endpoints(f,id){
 const arm=id>50,axis=arm?0:1,{vertices,mesh}=part(f,id);
 const pts=vertices.map((v,j)=>[mesh.points[j][axis],screen(v)]).sort((a,b)=>a[0]-b[0]);
 return [avg(pts.slice(-2).map(p=>p[1])),avg(pts.slice(0,2).map(p=>p[1]))]
}
function attach(f){
 const joint=i=>screen(f.world[i].slice(4));
 const h=part(f,5).mesh;
 const head=screen(point(f.world[5],(293-h.pivot[0]*520)/h.ppu,(165-h.pivot[1]*458)/h.ppu));
 const link=(i,dist)=>{
  const [a,b]=endpoints(f,i),r=angle(a,b);
  return [[b[0]-dist*Math.cos(r),b[1]-dist*Math.sin(r)],r-Math.PI/2]
 };
 return {head,tilt:-Math.atan2(f.world[5][1],f.world[5][0]),hip:avg([joint(36),joint(41)]),neck:avg([joint(24),joint(30)]),right:link(53,5),left:link(54,5),shin:[link(49,6),link(50,6)]}
}
const frame=t=>drawables(rig,stockPose(rig,tracks.Idle,t),geometry);
let helmet;
const bind=attach(frame(0));
function dress(ctx,a,armed){
 function at([x,y],rot,scale,fn){
  ctx.save();ctx.translate(x,y);ctx.rotate(rot);ctx.scale(scale,scale);ctx.lineJoin='round';ctx.lineCap='round';fn(ctx);ctx.restore()
 }
 const dr=a.tilt-bind.tilt,turn=Math.atan2(Math.sin(dr),Math.cos(dr));
 for(const [p,r] of a.shin)at(p,r,.86,greaveArt);
 at(a.hip,angle(a.neck,a.hip)-Math.PI/2,.68,c=>{
   const {paint}=drawingTools(c);
   paint('M-8 3 L9 5 Q11 25 4 38 L-1 32 -9 34 Q-5 19 -8 3Z','#9a2026',2.4);
   paint('M-4 7 L4 9 1 28Z','#ce4037');sashArt(c);
 });
 if(el('helmet').checked)at(a.head,turn,.109,c=>{
   c.imageSmoothingQuality='high';c.drawImage(helmet,-800,-716)
 });
 for(const [p,r] of [a.left,a.right])at(p,r,.88,c=>{
   const {paint,gradient}=drawingTools(c);
   paint('M-8 -25 Q0 -22 8 -25 L7 -7 Q1 -4 -7 -7Z',gradient(-8,0,8,0,[[0,'#a85b22'],[.6,'#ffcc6b'],[1,'#c77929']]),2);
   paint('M-8 -21 Q0 -18 8 -21 L8 -18 Q0 -15 -8 -18Z','#63291b');
 });
 if(armed)at(a.left[0],-.12+(a.left[1]-bind.left[1])*.65,1.25,shieldArt);
}
function overlay(c,f,a){
 c.save();c.lineWidth=1.8;
 const chain=(nodes,color)=>{
 c.strokeStyle=color;c.fillStyle='white';c.beginPath();
 nodes.forEach(([x,y],i)=>i?c.lineTo(x,y):c.moveTo(x,y));c.stroke();
 for(const [x,y] of nodes){c.beginPath();c.arc(x,y,2.5,0,Math.PI*2);c.fill();c.stroke()}
 };
 const j=i=>screen(f.world[i].slice(4));
 chain([a.head,a.neck,a.hip],'#24aa7a');
 for(const [s,e,p,col] of [[24,26,a.left[0],'#ed5732'],[30,32,a.right[0],'#1aa9ff'],[36,38,a.shin[1][0],'#ed5732'],[41,43,a.shin[0][0],'#1aa9ff']])chain([s<36?a.neck:a.hip,j(s),j(e),p],col);
 c.restore()
}
async function init(){
 if(self!==top)document.querySelector('header').style.display='none';
 let intervals=[];
 document.addEventListener('visibilitychange',()=>{previous=performance.now();intervals=[]});
 helmet=new Image();helmet.src='spartan-28-helmet.png';await helmet.decode();
 const ninja=new URLSearchParams(location.search).get('look')==='ninja';
 const vest=new Image(),band=new Image(),coat=new Image();
 if(ninja){
 vest.src='ninja-ref-vest.png';await vest.decode();
 document.querySelector('article:last-child').firstChild.nodeValue='16 号原背心 · 同骨架试穿';
 document.querySelector('small').firstChild.nodeValue='两侧共用 28 号待机 · 1 秒　';
 const refs=[['ninja-ref-vest.png','16 号原背心'],['ninja-jacket.png','生成上衣'],['ninja-flat-color-preview.png','忍者造型参考'],['ninja-ref-head.png','28 号头部模板'],['ninja-band.png','生成护额']];
 document.querySelector('main').insertAdjacentHTML('beforeend','<div style="display:grid;grid-template-columns:repeat(5,1fr);gap:10px;margin:14px 0">'+refs.map(([src,name])=>'<a style="font-size:13px;text-decoration:none" target="_blank" href="'+src+'"><img style="background:#efe9dc;width:100%;height:94px;object-fit:contain;display:block;margin-bottom:5px" src="'+src+'">'+name+'</a>').join('')+'</div>');
 band.src='ninja-band.png';coat.src='ninja-jacket.png';await Promise.all([band.decode(),coat.decode()]);
 el('look').innerHTML='<option>忍者舞装</option><option>原包护甲</option>';
 el('label').textContent='忍者舞装';el('helmet').nextSibling.textContent='护额';el('gear').nextSibling.textContent='上衣';
 document.title=document.querySelector('h1').textContent='忍者舞装 · 待机';
 document.querySelector('header a').href='character-action-preview.html#ninja/costume';
 }
 const atlas=Object.fromEntries(await Promise.all(Object.entries(textures).map(async([key,data])=>{let im=new Image();im.src=data.url;await im.decode();return [key,im]})));
 const off=document.createElement('canvas');off.width=1040;off.height=740;
 const renderer=new Renderer(off,atlas);
 const [left,right]=Array.from(document.querySelectorAll('canvas'),c=>{const ctx=c.getContext('2d');ctx.scale(2,2);return ctx});
 let running=true,t=0,previous=performance.now();
 function draw(){
  const f=frame(t),a=attach(f),spartan=el('look').selectedIndex===0,armed=el('gear').checked;
  const body=f.pieces.filter(({part:{node:i}})=>i===2||i===5||(i>=47&&i<=54));
  for(const ctx of [left,right])ctx.clearRect(0,0,W,H);
  if(!ninja&&spartan&&armed) {
   left.save();left.translate(...a.right[0]);left.rotate(-1.13+(a.right[1]-bind.right[1])*.45);left.scale(.86,.78);spearArt(left);left.restore();
  }
  renderer.paint({pieces:body});right.drawImage(off,0,0,W,H);
  if(!spartan)renderer.paint({pieces:f.pieces.filter(o=>o.part.node<107)});
  left.drawImage(off,0,0,W,H);
  if(ninja){
 const m=f.world[46],center=screen(m.slice(4));
 renderer.paint({pieces:body.filter(o=>![52,54,5].includes(o.part.node))});
 for(const ctx of spartan&&armed?[left,right]:[right]){ctx.clearRect(0,0,W,H);ctx.drawImage(off,0,0,W,H);
 ctx.save();ctx.translate(...center);ctx.rotate(-Math.atan2(m[1],m[0]));if(ctx===right)ctx.drawImage(vest,-31,-27,49,60);else ctx.drawImage(coat,-33,-27,54,70);ctx.restore();}
 renderer.paint({pieces:body.filter(o=>[52,54,5].includes(o.part.node))});right.drawImage(off,0,0,W,H);if(spartan&&armed)left.drawImage(off,0,0,W,H);
 if(spartan&&el('helmet').checked){left.save();left.translate(...a.head);left.rotate(a.tilt-bind.tilt);left.drawImage(band,-61,-30,104,35);left.restore()}
 }else if(spartan)dress(left,a,armed);
  if(el('bones').checked)for(const c of [left,right])overlay(c,f,a);
  el('timeline').value=Math.floor(t*60+1e-7);el('position').value=t.toFixed(3)+' s';el('timeline').setAttribute('aria-valuetext',el('position').value);
 }
 function play(b){running=b;el('play').textContent=b?'暂停':'播放';previous=performance.now()}
 function seek(n){play(false);t=(el('loop').checked?(n+60)%60:Math.max(0,Math.min(n,59)))/60;draw()}
 el('play').onclick=()=>{if(!running&&t>=59/60)t=0;play(!running)};
 el('prev').onclick=()=>seek(Math.floor(t*60+1e-7)-1);el('next').onclick=()=>seek(Math.floor(t*60+1e-7)+1);
 el('timeline').oninput=e=>seek(+e.target.value);
 for(const id of ['bones','gear','look','helmet'])el(id).onchange=()=>{el('label').textContent=el('look').value;el('helmet').disabled=el('gear').disabled=el('look').selectedIndex!==0;draw()};
 function tick(now){if(running){
 if(now>previous&&!document.hidden){
 intervals.push(now-previous);
 if(intervals.length>=120){
 const sorted=intervals.slice().sort((a,b)=>a-b);
 el('pace').textContent=Math.round(120000/intervals.reduce((a,b)=>a+b))+' fps · P95 '+sorted[113].toFixed(1)+' ms';
 intervals=[];
 }}
 t+=Math.max(0,now-previous)*Number(el('rate').value)/1000;if(t>=1){if(el('loop').checked)t%=1;else{t=59/60;play(false)}}draw()}previous=now;requestAnimationFrame(tick)}
 draw();requestAnimationFrame(tick)
}
init().catch(e=>el('position').value=e.message)

