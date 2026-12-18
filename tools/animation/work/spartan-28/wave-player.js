const clockRate=30000/1001, duration=268/60;
 const reference=el('reference'),full=el('fullFrame').getContext('2d');
 const mirror=el('liveCopy').getContext('2d'),stage=el('stage').getContext('2d');
 const copy=left.canvas.cloneNode(),shot={stoneCourt:true};
 const originX=-1.55,targetX=1.55,positions=[[originX,0],[targetX,0]];
 // Decode the actual gameplay once. Both viewers sample the same decoded frame,
 // including repeats, regardless of seek direction and video keyframe spacing.
 async function frames(){
   const data=await fetch(reference.dataset.src);
   if(!data.ok)throw Error('236S 实机视频无法读取');
   const url=URL.createObjectURL(await data.blob());
   const list=[];
   try{
     reference.src=url;
     for(let i=0;i<37;i++){
       await new Promise((ok,fail)=>{
         reference.onseeked=ok;reference.onerror=()=>fail(Error('无法解码原片'));
         reference.currentTime=(i+.25)/clockRate;
       });
       list.push(await createImageBitmap(reference));
     }
   }finally{URL.revokeObjectURL(url)}
   return list;
 }
 const [court,enemy,sourceFrames]=await Promise.all([makeTournament(shot),prepareOpponent(),frames()]);
 const caster=actor(left.canvas,1),target=actor(enemy(0),-1);
 const wave=await originalWave(court);
 shot.direct=wave.direct;
 shot.render=wave.render;
 // Preserve 236S poses and snap cuts. Stretch only the held phases to
 // the arena effect's charge, first beam, sustained stream and release.
 const events=[[0,0],[5,10],[8,16],[10,38],[13,134],[14,140],[15,144],[20,151],[22,166],[27,239],[29,248],[31,253],[32,254],[36,266],[37,268]];
 function match(x,col){
   const i=Math.max(1,events.findIndex(e=>e[col]>=x));
   const a=events[i-1],b=events[i];
   return a[1-col]+(x-a[col])/(b[col]-a[col])*(b[1-col]-a[1-col]);
 }
 const push=waveStudy(15).arms;
 const launchX=originX+((push[0][4]+push[1][4])*.5-254)*.0052;
 const impact=wave.firstContact(targetX-launchX);
 const hitFrame=Number.isFinite(impact)?match(impact*60,1):Infinity;
 let running=true,t=0,previous=performance.now();
 const keys=waveMarks.filter(m=>m[1]&&![5,8,14,29].includes(m[0])).map(([frame,name])=>{
   const b=document.createElement('button');b.textContent=name;b.onclick=()=>seek(match(frame,0));el('marks').append(b);return [frame,b];
 });
 for(const key of ['fx','guide','bones','oblique'])el(key).onchange=()=>draw();
 function draw(){
   const frame=match(t*60,1),index=Math.min(36,Math.floor(frame+1e-5)),s=waveStudy(frame);
   const pose=spiritPose(t,s),f=drawables(rig,pose,geometry);
   left.clearRect(0,0,W,H);
   const pieces=giPieces(f.pieces,true);
   renderer.paint({pieces});left.drawImage(off,0,0,W,H);
   const yaw=el('oblique').checked?42:0;
   const unit=.0052;
   const palms=sealChains.map(c=>screen(c.palm(f.world)));
   const reach=((palms[0][0]+palms[1][0])*.5-254)*unit;
   const palm=[originX+reach,(304-(palms[0][1]+palms[1][1])*.5)*unit,0];
   const recoil=t<impact?0:.27*sealEase(hitFrame,23,frame)*(1-sealEase(30,36,frame));
   // The source holds its first contact for six frames. Drive the 28
   // response separately from the advancing wavefront, then settle to Idle.
   const struck=t>=impact&&index<36;
   const phase=frame<21?.12*(frame-hitFrame)/(21-hitFrame):.12+.88*(frame-21)/15;
   enemy(index>=36?0:t,struck?hit28:null,Math.max(0,phase));
   caster(originX,0,0);target(targetX+recoil,0,0);
   wave.update(t,palm,originX,el('fx').checked,yaw);
   stage.drawImage(court.view('court',yaw,0,positions,true),0,0);
   mirror.drawImage(stage.canvas,0,0);
   if(el('bones').checked)overlay(left,f.world);
   if(el('guide').checked){
     const ctx=copy.getContext('2d');ctx.clearRect(0,0,copy.width,copy.height);ctx.drawImage(left.canvas,0,0);
     left.clearRect(0,0,W,H);left.drawImage(copy,125,16,W,H);
     left.save();left.translate(-125,-14);drawSealStudy(left,t,false,s);left.restore();
   }
   const ref=sourceFrames[index];
   right.drawImage(ref,0,220,610,434,0,0,W,H);
   full.drawImage(ref,0,0);
   el('stamp').textContent=(182.37+index/clockRate).toFixed(3)+' s';
   el('num').textContent='236S · '+(index+1)+' / 37';
   el('label').textContent='气功舞装 · '+s.name;
   const active=keys.findLastIndex(([i])=>i<=index);
   keys.forEach(([,b],i)=>b.setAttribute('aria-pressed',i===active));
   el('position').value=t.toFixed(3)+' s';el('timeline').value=Math.min(267,Math.floor(t*60+1e-5));
 }
 const count=268;
 function play(on){running=on;previous=performance.now();el('play').textContent=running?'暂停':'播放'}
 function seek(i){play(false);t=(el('loop').checked?(i+count)%count:Math.min(267,Math.max(0,i)))/60;draw()}
 el('timeline').oninput=e=>seek(+e.target.value);
 el('prev').onclick=()=>seek(Math.ceil(t*60-1e-5)-1);
 el('next').onclick=()=>seek(Math.floor(t*60+1e-5)+1);
 el('play').onclick=()=>{if(!running&&t*60>=267)t=0;play(!running)};
 function tick(now){
   if(running&&!document.hidden){
     t+=Math.max(0,now-previous)*Number(el('rate').value)/1000;
     if(t>=duration){if(el('loop').checked)t%=duration;else{seek(267);return requestAnimationFrame(tick)}}
     draw();
   }
   previous=now;requestAnimationFrame(tick)
 }
 draw();requestAnimationFrame(tick);
}
init().catch(e=>{el('position').value=e.message;console.error(e)});
