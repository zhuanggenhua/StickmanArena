 const effect=AnimeTrioEffects.kaioken, count=Math.round(effect.duration*60);
 const settings={casterX:-1.55/.0104,ground:0,stopAt:Infinity};
 const shot={stoneCourt:true},positions=[[-1.55,0],[1.55,0]];
 const stage=el('stage').getContext('2d'),copy=left.canvas.cloneNode(),cc=copy.getContext('2d');
 // Decode the two short source shots once so backwards stepping and hold
 // frames never depend on approximate video seeking during playback.
 async function decodeShot(name){
   const response=await fetch('kaioken-game-'+name+'.mp4');
   if(!response.ok)return null;
   const url=URL.createObjectURL(await response.blob()),movie=document.createElement('video'),frames=[];
   try{
     movie.muted=true;movie.src=url;
     for(let i=0;i<60;i++){
       await new Promise((ok,fail)=>{
         movie.onseeked=ok;movie.onerror=()=>fail(Error('无法解码 '+name));
         movie.currentTime=(i+.25)/30;
       });
       frames.push(await createImageBitmap(movie));
     }
   }finally{URL.revokeObjectURL(url)}
   return frames;
 }
 const [court,enemy,on,hold]=await Promise.all([makeTournament(shot),prepareOpponent(),decodeShot('on'),decodeShot('hold')]);
 const actorArt=left.canvas.cloneNode(),skin=actorArt.getContext('2d');
 const caster=actor(actorArt,1),target=actor(enemy(0),-1),field=kaiField(court,actorArt,settings);
 shot.direct=field.direct;shot.render=field.render;
 let t=0,previous=performance.now(),running=true;
 const marks=[[0,'起势'],[8,'抬臂'],[15,'下压'],[19,'爆气'],[30,'外焰'],[42,'风压'],[75,'维持'],[114,'解除']];
 const keys=marks.map(([frame,name])=>{
   const button=document.createElement('button');button.textContent=name;
   button.onclick=()=>{settings.stopAt=Infinity;seek(frame*2)};
   el('marks').append(button);return button;
 });
 function draw(){
   const s=effect.sample(t,settings),study=kaiStudy(t,s.stop);
   const pos=study.blend>0?spiritPose(Math.min(t,1.5),study)
     :stockPose(rig,tracks.idle,(.035+t-s.stop-.48)%tracks.idle.length);
   if(study.blend>.01){
     // The shot is filmed from the back. Keep both rising arms visible
     // against the larger, blank round head in our frontal presentation.
     pos[30].order=15;
     if(Math.min(t,s.stop)<14/30){
       pos[43].order=16;pos[44].order=17;pos[14].order=18;pos[20].order=19;
       pos[45].order=21;pos[46].order=22;
     }
   }
   const f=drawables(rig,pos,geometry);
   renderer.paint({pieces:giPieces(f.pieces,true)});
   left.clearRect(0,0,W,H);left.drawImage(off,0,0,W,H);
   skin.clearRect(0,0,actorArt.width,actorArt.height);skin.drawImage(left.canvas,0,0);
   const enabled=el('fx').checked,yaw=el('oblique').checked?42:0;
   if(enabled && s.power>0){
     skin.save();skin.globalCompositeOperation='source-atop';
     skin.fillStyle='rgba(249,27,43,'+s.power*.29+')';skin.fillRect(0,0,actorArt.width,actorArt.height);skin.restore();
   }
   enemy(t);caster(-1.55,0,yaw);target(1.55,0,yaw);
   field.update(t,enabled,yaw);
   stage.drawImage(court.view('court',yaw,0,positions,true),0,0);
   if(el('bones').checked)overlay(left,f.world);
   if(el('guide').checked){
     cc.clearRect(0,0,copy.width,copy.height);cc.drawImage(left.canvas,0,0);
     left.clearRect(0,0,W,H);left.drawImage(copy,125,16,W,H);
     left.save();left.translate(-125,-14);
     drawSealStudy(left,t,false,study.blend<1?sealTransition(f.world,pos):study);left.restore();
   }
   const stamp=Math.min(t,s.stop),later=stamp>=2;
   const index=Math.min(59,Math.floor((stamp-(later?2:0))*30+1e-6));
   const image=(later?hold:on)?.[index];
   right.clearRect(0,0,W,H);right.fillStyle='#101315';right.fillRect(0,0,W,H);
   if(image)right.drawImage(image,0,(H-W*9/16)/2,W,W*9/16);
   else{right.fillStyle='#edf0ee';right.font='18px system-ui';right.fillText('原片视频缺失',185,180);}
   el('full').href=later?'kaioken-game-hold.mp4':'kaioken-game-on.mp4';
   el('num').textContent=(image?'':'原片视频缺失 · ')+(later?'贴身焰':'实机发动')+' · '+(index+1)+' / 60 · '+(index/30).toFixed(3)+' s'+(t>=s.stop?' · 停帧':'');
   el('label').textContent='界王拳 · '+s.state;
   el('stop').textContent=Number.isFinite(settings.stopAt)?'恢复默认':t>=3.8?'回到起势':'此刻解除';
   const k=t>=s.stop?7:marks.findLastIndex(([frame])=>frame<=t*30+1e-6);
   keys.forEach((button,i)=>button.setAttribute('aria-pressed',i===k));
   el('position').value=t.toFixed(3)+' s';el('timeline').value=Math.min(count-1,Math.floor(t*60+1e-6));
 }
 function play(on){running=on;previous=performance.now();el('play').textContent=on?'暂停':'播放'}
 function seek(i){play(false);t=(el('loop').checked?(i+count)%count:Math.max(0,Math.min(count-1,i)))/60;draw()}
 el('timeline').oninput=e=>seek(+e.target.value);
 el('prev').onclick=()=>seek(Math.ceil(t*60-1e-5)-1);
 el('next').onclick=()=>seek(Math.floor(t*60+1e-5)+1);
 el('play').onclick=()=>{if(!running&&t*60>=count-1)t=0;play(!running)};
 el('stop').onclick=()=>{
   if(Number.isFinite(settings.stopAt)){settings.stopAt=Infinity;seek(0);return}
   if(t>=3.8){seek(0);return}
   settings.stopAt=t;draw();play(true);
 };
 for(const key of ['fx','guide','bones','oblique'])el(key).onchange=draw;
 function tick(now){
   if(running&&!document.hidden){
     t+=Math.max(0,now-previous)*Number(el('rate').value)/1000;
     if(t>=effect.duration){
       if(el('loop').checked)t%=effect.duration;
       else{play(false);t=(count-1)/60}
     }
     draw();
   }
   previous=now;requestAnimationFrame(tick);
 }
 draw();requestAnimationFrame(tick);
}
init().catch(e=>{el('position').value=e.message;console.error(e)});
