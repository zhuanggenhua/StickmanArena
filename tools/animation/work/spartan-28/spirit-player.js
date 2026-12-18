 const layout=spiritLayout(-1.55,1.55);
 const shot={stoneCourt:true,x:layout.impact,z:0,size:layout.radius/3.18,depth:layout.radius*.116};
 const [court,enemy]=await Promise.all([makeTournament(shot),prepareOpponent()]);
 const stage=el('stage').getContext('2d'),copy=left.canvas.cloneNode(),positions=[[layout.left,0,0],[layout.impact,0,-1]];
 const release=1.9,offset=2-release;
 const duration=layout.timeline.duration-offset;
 const hit=layout.timeline.impactAt-offset,land=layout.timeline.groundAt-offset;
 const landmarks=[release,hit];
 const field=makeSpiritField(court,layout);
 shot.direct=field.direct;
 // Map the archive's 1.57–2.00 s throw onto the rig's quick forward pass.
 const forward=103/60;
 const simRate=t=>t<forward?1.57/forward:t<release?.43/(release-forward):1;
 const simTime=t=>t<forward?t*simRate(t):t<release?1.57+(t-forward)*simRate(t):t+offset;
 el('timeline').max=Math.round(duration*60)-1;
 el('touch').onclick=()=>seek(Math.ceil(land*60));
 el('wake').onclick=()=>seek(Math.round((hit+1.16)*60));
 el('oblique').onchange=()=>draw();
 // Keep rig painting at its original resolution. Only the alpha-tested
 // silhouettes participate in depth, including the space between the legs.
 const caster=actor(left.canvas,1),target=actor(enemy(0),-1);
 // Original spirit-anime-arena.mp4: release 2.0, impact computed by
 // the unmodified DragonSpiritAnimeArena.timeline(layout).
 const sourceHit=layout.source.impactAt;

 const legacy=el('legacy'),mirror=el('liveCopy').getContext('2d'),mode=el('syncMode');
 let archiveURL;
 // The static preview host may not support HTTP range requests.
 async function loadLegacy(){
   const res=await fetch('dbfz-entire-lv3.mp4');
   if(!res.ok)throw Error('旧版录像读取失败 '+res.status);
   archiveURL=URL.createObjectURL(await res.blob());
   legacy.src=archiveURL;
 }
 const unavailable=()=>{el('legacyTime').textContent='录像不可用'};
 legacy.onerror=unavailable;
 loadLegacy().catch(err=>{unavailable();console.error(err)});
 addEventListener('pagehide',e=>{if(archiveURL&&!e.persisted)URL.revokeObjectURL(archiveURL)});
 function matchTime(value,inverse=false){
   if(mode.selectedIndex)return [value,1];
   const points=refs[2][1],axis=Number(inverse);
   if(inverse&&value>=points.at(-2)[1])return [hit+1.5,0];
   let j=1;
   while(j<points.length-1&&value>points[j][axis])j++;
   const a=points[j-1],b=points[j],speed=(b[1-axis]-a[1-axis])/(b[axis]-a[axis]);
   return [a[1-axis]+(value-a[axis])*speed,speed];
 }
 function nextSpiritTime(dt){
   if(!legacy.readyState||legacy.error||!legacy.src)return t+dt;
   if(legacy.seeking)return t;
   if(legacy.ended)return duration;
   if(legacy.paused||t>=hit+1.5)return t+dt;
   return matchTime(legacy.currentTime,true)[0];
 }
 function syncLegacy(){
   const [time,speed]=matchTime(t);
   el('liveTime').value=t.toFixed(3)+' s';
   if(legacy.readyState<1||legacy.error)return;
   const frame=Math.min(245,Math.round(time*30));
   const desired=(frame+.25)/30;
   const hold=!mode.selectedIndex&&t>=hit+1.5;
   if(!running||hold||document.hidden){
     legacy.pause();
     if(!legacy.seeking&&Math.abs(legacy.currentTime-desired)>.001)legacy.currentTime=desired;
   }else{
     const rate=Math.max(.0625,speed*Number(el('rate').value));
     if(legacy.playbackRate!==rate)legacy.playbackRate=rate;
     if(!legacy.seeking&&(legacy.ended||Math.abs(legacy.currentTime-time)>.35))legacy.currentTime=desired;
     if(legacy.paused)legacy.play().catch(err=>{if(err.name!=='AbortError')unavailable()});
   }
   el('legacyTime').value=legacy.seeking?'定位中':(57.221+Math.floor(legacy.currentTime*30+1e-6)/30).toFixed(3)+' s';
 }
 legacy.onloadedmetadata=legacy.onseeked=syncLegacy;
 document.addEventListener('visibilitychange',syncLegacy);
 mode.onchange=()=>{
   el('syncNote').textContent=mode.selectedIndex===0?
     '共用进度条，右侧显示实机原片时码。余光结束后定格，略过 KO 字样。':
     '从实机 57.221 秒起等速对照，完整片段可点开实机原片。';
   syncLegacy();
 };
 el('peak').onclick=()=>seek(Math.round((hit+.79)*60));
 el('compare').onchange=()=>{
   el('prior').hidden=!el('compare').checked;
   el('duo').classList.toggle('pair',el('compare').checked);draw();
 };
 const oldFx=el('oldFx');
 const refs=[
   ['dbz-buu-spirit-phase-comparison.mp4',[[0,0],[1.715,2.37],[1.9,3.1],[land-.04,7.43],[land,8],[(land+hit)/2,9],[hit,10.323],[hit+.19,10.567],[hit+.99,13.833],[duration,17.8]]],
   [oldFx.dataset.src,[[0,0],[forward,1.57],[release,2],[hit,sourceHit],[duration,sourceHit+duration-hit]]],
   // BV11s411M7oV, decoded source frames 13..258. Align events, not shot durations.
   ['dbfz-entire-lv3.mp4',[[0,0],[.43,8/30],[1.467,51/30],[forward,2.15],
     [release,90/30],[2.2,108/30],[2.65,141/30],[land,5.38],[hit,197/30],
     [hit+.20,203/30],[hit+.80,221/30],[hit+1.16,232/30],[hit+1.5,242/30],[duration,242/30]]]
 ];
 const menu=el('fxRef'),stamp=el('fxStamp');
 let sourceURL,request=0;
 async function loadRecording(){
   const seq=++request,src=refs[menu.selectedIndex][0];
   stamp.textContent='载入中';stamp.href=src;
   const res=await fetch(src);
   if(!res.ok)throw Error('录像读取失败 '+res.status);
   const bytes=await res.blob();if(seq!==request)return;
   if(sourceURL)URL.revokeObjectURL(sourceURL);
   sourceURL=URL.createObjectURL(bytes);oldFx.src=sourceURL;
 }
 addEventListener('pagehide',e=>{if(sourceURL&&!e.persisted)URL.revokeObjectURL(sourceURL)});
 menu.onchange=()=>loadRecording().catch(err=>{stamp.textContent=err.message;console.error(err)});
 menu.onchange();
 function compareFrame(time){
   if(el('prior').hidden||oldFx.readyState<1||oldFx.seeking)return;
   const idx=menu.selectedIndex,points=refs[idx][1];
   let j=1;while(j<points.length-1&&time>points[j][0])j++;
   const [a,b]=points[j-1],[c,d]=points[j];
   const mapped=Math.min(oldFx.duration-1/30,b+(d-b)*(time-a)/(c-a));
   const target=idx===2?(Math.round(mapped*30)+.1)/30:mapped;
   const seconds=idx===2?57.221+Math.round(target*30)/30:idx?target:target<8?970+target:1229+5/30+target-8;
   stamp.textContent=Math.floor(seconds/60)+':'+(seconds%60).toFixed(3).padStart(6,'0')+' · 全幅';
   if(Math.abs(oldFx.currentTime-target)>1/120)oldFx.currentTime=target;
 }
 oldFx.onseeked=oldFx.onloadedmetadata=()=>compareFrame(t);
 const keys=spiritKeys.map(k=>{
   const b=document.createElement('button');b.textContent=k.name;
   b.onclick=()=>seek(k.f);el('marks').append(b);return b;
 });
 let running=true,t=0,previous=performance.now();
 mode.onchange();
 el('play').addEventListener('click',()=>queueMicrotask(syncLegacy));
 function draw(){
   const study=spiritStudy(t),pose=spiritPose(t,study),f=drawables(rig,pose,geometry);
   left.clearRect(0,0,W,H);
   const pieces=giPieces(f.pieces,true);
   renderer.paint({pieces});left.drawImage(off,0,0,W,H);

   const c=stage;
   c.setTransform(2,0,0,2,0,0);
   const enabled=el('fx').checked,age=t-hit;
   const fracture=enabled&&age>=0?Math.min(90,1+Math.floor(age*60)):0;
   const yaw=el('oblique').checked?42:0;
   const recoil=enabled ? .32*sealEase(0,.31,age)*(1-sealEase(.32,.92,age)):0;
   // The victim lands on the lowered central slab. The shadow follows
   // the floor separately, even while the body is still in the air.
   const bed=fracture?-shot.depth:0;
   const drop=fracture?shot.depth*(1-sealEase(.32,.64,age)):0;
   const hop=enabled?Math.max(0,age*(.54-age))*4.86:0;
   enemy(t);caster(layout.left,0,yaw);target(layout.impact+recoil,hop+drop,yaw,bed);
   field.prepare(simTime(t),enabled);
   const surface=court.view('court',yaw,fracture,positions,true);
   if(enabled)field.composite();
   c.drawImage(surface,0,0,960,400);
   mirror.drawImage(stage.canvas,0,0);syncLegacy();
   compareFrame(t);
   if(el('bones').checked)overlay(left,f.world);
   if(el('guide').checked){
     const ctx=copy.getContext('2d');ctx.clearRect(0,0,copy.width,copy.height);ctx.drawImage(left.canvas,0,0);
     left.clearRect(0,0,W,H);left.drawImage(copy,125,16,W,H);
     left.save();left.translate(-125,-14);
     drawSealStudy(left,t,false,study.blend<1?sealTransition(f.world,pose):study);left.restore();
   }
   const i=study.index,phase=t<.2?'待机接入':t>2.32?'返回待机':t>103/60&&t<113/60?'前送补间':spiritKeys[i].name;
   el('label').textContent='气功舞装 · '+phase;
   if(el('ref').dataset.i!==String(i)){
     el('ref').dataset.i=i;el('ref').src=el('full').href='goku-spirit-context/source/stage-0'+i+'.png';
     el('num').textContent='动作参考 '+(i+1)+' / 4';
     keys.forEach((b,j)=>b.setAttribute('aria-pressed',String(i===j)));
   }
   el('timeline').value=Math.min(count-1,Math.floor(t*60+1e-6));el('position').value=t.toFixed(3)+' s';
 }
 el('guide').onchange=el('fx').onchange=draw;
