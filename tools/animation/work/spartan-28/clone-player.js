  const pose=clonePose(t),f=drawables(rig,pose,geometry);
  left.clearRect(0,0,W,H);
  /*COSTUME*/
  if(pose.sign?.length){
    renderer.paint({pieces:pieces.filter(o=>[45,46].includes(o.part.node))});
    left.drawImage(off,0,0,W,H);
    drawSealDigits(left,pose);
  }
  const c=el('stage').getContext('2d');
  const arena=el('arena').value;
  c.setTransform(2,0,0,2,0,0);
  c.drawImage(court.view(arena,+el('yaw').value,breakFrame,positions),0,0,960,400);
  const damage=Number(el('loss').value),hit=1.65;
  const actors=arena==='court'||arena==='wide'||arena==='stands';
  function silhouette(sheet,ink){
    ink.clearRect(0,0,W,H);ink.drawImage(sheet,0,0,W,H);
    ink.globalCompositeOperation='source-in';ink.fillStyle='#132f48';ink.fillRect(0,0,W,H);
    ink.globalCompositeOperation='source-over';
  }
  const foe=actors?opponent(t):null;
  if(actors){
    silhouette(left.canvas,shadowMask.getContext('2d'));
    silhouette(foe,foeMask.getContext('2d'));
  }
  const formation=positions.map(([X,Z,order])=>({X,Z,order,p:court.project(X,Z)}));
  const heroX=formation.find(a=>a.order===0).p[0],enemyX=formation.find(a=>a.order===-1).p[0];
  formation.sort((a,b)=>a.p[2]-b.p[2]);
  if(actors)for(const {X,Z,order,p} of formation){
    const enemy=order===-1,clone=order>0;
    const facing=(enemy?heroX:enemyX)<p[0]?-1:1;
    const lost=order>0&&damage>=order&&t>=hit;
    const age=lost?t-hit:t-.68;
    const [x,y,k]=p;
    // Scale the full rig, smoke and contact shadows together. The lane
    // spacing at the back is the limit on readable silhouette height.
    const size=k;
    c.save();c.translate(x,y);c.scale(size,size);
    const visible=!clone||(!lost&&t>=.76);
    if(visible){
      const [sx,sy]=court.project(X,Z,true);
      c.save();c.globalAlpha=.27;
      c.transform(.52*facing,0,(x-sx)/(size*216),(y-sy)/(size*216),0,0);
      c.drawImage(enemy?foeMask:shadowMask,-254,-304);c.restore();
      c.save();c.scale(1,.18);
      const shade=c.createRadialGradient(0,0,0,0,0,39);
      shade.addColorStop(0,'rgba(9,22,39,.48)');
      shade.addColorStop(1,'rgba(9,22,39,0)');
      c.fillStyle=shade;c.fillRect(-39,-39,78,78);c.restore();
    }
    // Keep both smoke layers in the same local space as their owner.
    let front;
    if(clone&&age>=0&&age<.716){
      c.save();c.translate(0,-60);c.scale(.69,.78);
      front=window.substitutionSmoke(c,0,0,age);c.restore();
    }
    if(visible){
      c.save();c.scale(.52*facing,.52);c.imageSmoothingQuality='high';
      c.drawImage(enemy?foe:left.canvas,-254,-304,W,H);c.restore();
    }
    if(front){c.translate(0,-60);c.scale(.69,.78);front()}
    c.restore();
  }
  if(enlarged)enlarged.getContext('2d').drawImage(surface,0,0);
  const mode=el('guide').value,frame=Math.round(t*60);
  const sample=sealSample(frame/60),key=sample.k;
  const inside=frame>=sealFrames[0]&&frame<=sealFrames.at(-1);
  const label=inside?sealMarks.samples[key].name:frame<sealFrames[0]?'待机接入':'返回待机';
  if(el('bones').checked)overlay(left,f.world);
  if(mode!=='rig'){
    if(mode==='pair'){
      const copy=studyCopy.getContext('2d');
      copy.clearRect(0,0,studyCopy.width,studyCopy.height);
      copy.drawImage(left.canvas,0,0);
    }
    left.clearRect(0,0,W,H);
    if(mode==='pair'){
      left.drawImage(studyCopy,130,28,W,H);
      left.save();left.translate(-130,0);
    }
    const raw=mode==='raw';
    drawSealStudy(left,t,raw,inside||raw?null:sealTransition(f.world,pose));
    if(mode==='pair')left.restore();
  }
  const mark=sealMarks.samples[key];
  el('label').textContent=el('guide').selectedOptions[0].text+' · '+label+(!inside&&mode!=='rig'?(mode==='raw'?'（原稿定格）':' · 项目衔接'):mode!=='rig'&&mark.smoke?' · 虚线为推测':'');
  const stamp=mark.at+(frame-sealFrames[key])/60;
  el('sealStamp').textContent=inside?'1:'+(stamp-60).toFixed(3):'衔接段';
  keyButtons.forEach((button,i)=>button.setAttribute('aria-pressed',String(inside&&key===i)));
  el('timeline').value=Math.min(161,Math.floor(t*60+1e-6));el('position').value=t.toFixed(3)+' s';
 }
 el('loss').onchange=()=>{t=1.32;play(true);draw()};
 const studyCopy=left.canvas.cloneNode();
 el('guide').onchange=draw;
 let sealVideo,queuedTime;
 function showMark(){
   if(!sealVideo||queuedTime==null)return;
   sealVideo.mute();
   if(sealVideo.getPlayerState()===2){
     sealVideo.seekTo(queuedTime,true);queuedTime=null;
   }else if(sealVideo.getPlayerState()===1)sealVideo.pauseVideo();
   else sealVideo.playVideo();
 }
 function locateMark(i){
   seek(sealFrames[i]);
   queuedTime=sealMarks.samples[i].at;
   showMark();
 }
 const keyButtons=sealMarks.samples.map((m,i)=>{
   const button=document.createElement('button');
   button.textContent=m.name;button.title='定位原片约 1:'+(m.at-60).toFixed(3);
   button.onclick=()=>locateMark(i);el('sealKeys').append(button);
   return button;
 });
 el('seal').onclick=()=>locateMark(5);
 window.onYouTubeIframeAPIReady=()=>new YT.Player('sealVideo',{events:{onReady:e=>{
   sealVideo=e.target;showMark();
 },onStateChange:e=>{
   if(queuedTime!=null&&(e.data===1||e.data===2))showMark();
 }}});
 const api=document.createElement('script');
 api.src='https://www.youtube.com/iframe_api';document.head.append(api);

 const surface=el('stage'),yaw=el('yaw');
 const shadowMask=document.createElement('canvas');shadowMask.width=W;shadowMask.height=H;
 const foeMask=shadowMask.cloneNode();
 // The duel axis is the caster's forward direction on the XZ plane.
 // Keep the formation in that local frame, independent of camera yaw.
 const halfGap=1.55, baseline=0;
 const caster=[-halfGap,baseline,0], rival=[halfGap,baseline,-1];
 function cloneFormation(origin,target){
   const [x,z]=origin,dx=target[0]-x,dz=target[1]-z;
   const distance=Math.hypot(dx,dz);
   if(!distance)throw Error('The duel axis needs distinct fighter positions');
   const forwardX=dx/distance,forwardZ=dz/distance;
   const rightX=-forwardZ,rightZ=forwardX;
   const flank=1.65,stagger=.25;
   const offsetX=rightX*flank-forwardX*stagger;
   const offsetZ=rightZ*flank-forwardZ*stagger;
   return [origin,[x+offsetX,z+offsetZ,1],[x-offsetX,z-offsetZ,2],target];
 }
 const positions=cloneFormation(caster,rival);
 const sideAngle=48;
 let enlarged=null;
 // The stage can be damaged while the skill is paused. Looping the skill
 // never repairs the stage, and the user can inspect a frozen debris frame.
 let breakFrame=0,burst=null;
 const damageBars=new Set();
 function showBreak(i){
   breakFrame=i;
   for(const bar of damageBars){
     bar.querySelector('input').value=i;
     bar.querySelector('output').textContent=(i/60).toFixed(2)+' s';
     bar.querySelector('button').textContent=burst!==null?'暂停破坏':i===100?'重播破坏':i?'继续破坏':'破坏台面';
   }
   draw();
 }
 function haltBurst(){
   if(burst!==null)cancelAnimationFrame(burst);
   burst=null;
 }
 function bindDamage(bar){
   damageBars.add(bar);
   const [playBreak,restore]=bar.querySelectorAll('button');
   playBreak.onclick=()=>{
     if(burst!==null){haltBurst();showBreak(breakFrame);return}
     const start=breakFrame===100?0:breakFrame;
     let then;
     function step(now){
       then??=now;
       const frame=Math.min(100,start+Math.round((now-then)*.06));
       burst=frame<100?requestAnimationFrame(step):null;
       if(frame!==breakFrame||frame===start)showBreak(frame);
     }
     burst=requestAnimationFrame(step);
   };
   restore.onclick=()=>{haltBurst();showBreak(0)};
   bar.querySelector('input').oninput=e=>{haltBurst();showBreak(+e.target.value)};
 }
 const damageBar=el('shatter').parentElement;
 bindDamage(damageBar);
 function rotateTo(degrees){
   yaw.value=degrees;el('degrees').value=yaw.value+'°';draw();
 }
 yaw.oninput=()=>rotateTo(yaw.value);
 const homeAngle=mode=>mode==='stands'?-141:0;
 function selectScene(key,angle=homeAngle(key)){
   el('arena').value=key;
   rotateTo(angle);
 }
 el('home').onclick=()=>selectScene('court');
 el('saveStage').onclick=()=>{
   const resume=running;
   play(false);
   // The hub's embedded player is smaller than the full page viewport.
   const doc=parent.document,modal=doc.createElement('dialog');
   modal.style.cssText='background:#131a1d;color:#fff;border:1px solid #425056;padding:12px;width:min(94vw,1920px);max-width:96vw;box-sizing:border-box';
   modal.innerHTML='<div style="display:flex;gap:10px;align-items:center;margin-bottom:10px"><strong style="flex:1">天下第一武道会 · 1920 × 800</strong><button>原尺寸</button><a style="color:#ffbf76">保存 PNG</a><button>关闭</button></div><div style="overflow:auto;max-height:78vh"><img alt="影分身舞台全幅" style="display:block;width:100%;max-width:none"></div>';
   const img=modal.querySelector('img'),save=modal.querySelector('a'),[zoom,close]=modal.querySelectorAll('button');
   img.src=save.href=surface.toDataURL('image/png');
   save.download='tournament-'+el('arena').value+'-'+el('timeline').value+'.png';
   zoom.onclick=()=>{
     const full=img.style.width==='100%';
     img.style.width=full?'1920px':'100%';
     zoom.textContent=full?'适应窗口':'原尺寸';
     img.parentElement.scrollLeft=(img.width-img.parentElement.clientWidth)/2;
   };
   close.onclick=()=>modal.close();
   modal.onclose=()=>{modal.remove();if(resume)play(true)};
   doc.body.appendChild(modal);modal.showModal();
 };
 function bindOrbit(canvas){
   let drag;
   canvas.onpointerdown=e=>{
     if(!e.isPrimary||e.button!==0)return;
     canvas.setPointerCapture(e.pointerId);drag=[e.clientX,+yaw.value];
   };
   canvas.onpointermove=e=>{
     if(drag&&canvas.hasPointerCapture(e.pointerId)){
       const heading=drag[1]+(drag[0]-e.clientX)*135/canvas.clientWidth;
       rotateTo(((heading+540)%360)-180);
     }
   };
   canvas.onlostpointercapture=()=>drag=null;
 }
 bindOrbit(surface);
 el('arena').onchange=()=>selectScene(el('arena').value);
 el('formation').onclick=()=>selectScene('court',sideAngle);
 yaw.value=homeAngle(el('arena').value);
 el('degrees').value=yaw.value+'°';
 el('theater').onclick=()=>{
   const doc=parent.document,d=doc.createElement('dialog');
   d.style.cssText='background:#111719;color:#fff;border:1px solid #425056;padding:10px;width:min(97vw,1920px,207vh);max-width:98vw;box-sizing:border-box';
   d.innerHTML='<div style="display:flex;align-items:center;gap:8px;margin-bottom:8px;white-space:nowrap;overflow-x:auto"><strong style="flex:1">天下第一武道会</strong><button>主视角</button><button>侧看站位</button><button>背面</button><button></button><button>关闭</button></div><canvas width="1920" height="800" style="cursor:grab;display:block;width:100%;touch-action:pan-y" aria-label="可拖动的三维武道会"></canvas>';
   const [front,side,back,mode,exit]=d.querySelectorAll('button');
   const pit=doc.createElement('button');
   const wide=doc.createElement('button');
   mode.after(wide,pit);
   const caption=()=>{
     mode.textContent=el('arena').value==='hall'?'看影分身':'空场近景';
     pit.textContent=el('arena').value==='pit'?'看影分身':'俯看破坏';
     wide.textContent=el('arena').value==='wide'?'门楼近景':'门楼全景';
   };
   function switchMode(key){selectScene(el('arena').value===key?'court':key);caption()}
   mode.onclick=()=>switchMode('hall');
   pit.onclick=()=>switchMode('pit');
   wide.onclick=()=>switchMode('wide');
   front.onclick=()=>{selectScene('court');caption()};
   side.onclick=()=>{selectScene('court',sideAngle);caption()};
   back.onclick=()=>{
     const home=homeAngle(el('arena').value);
     rotateTo(home>0?home-180:home+180);
   };
   enlarged=d.querySelector('canvas');bindOrbit(enlarged);
   const cloned=doc.importNode(damageBar,true);
   cloned.querySelector('input').value=breakFrame;
   cloned.querySelector('button').removeAttribute('id');
   cloned.style.cssText='display:flex;align-items:center;gap:10px;margin-top:10px;white-space:nowrap';
   cloned.querySelector('input').style.cssText='flex:1;min-width:0;margin:0';
   d.appendChild(cloned);bindDamage(cloned);
   const leave=()=>{damageBars.delete(cloned);enlarged=null;d.remove();window.removeEventListener('pagehide',leave)};
   d.onclose=leave;exit.onclick=()=>d.close();
   window.addEventListener('pagehide',leave);
   caption();doc.body.appendChild(d);d.showModal();draw();
 };
