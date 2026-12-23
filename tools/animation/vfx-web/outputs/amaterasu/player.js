(() => {
  'use strict';
  const el=id=>document.getElementById(id),params=new URLSearchParams(location.search),study=params.get('view')==='study';
  const initial=params.get('take')==='initial';
  const mobile=params.get('take')==='mobile',legacy=initial||mobile;
  const model=AmaterasuModel,track=model.createTrack(),cast=model.createCast({targetAt:t=>track.at(t),ignitionFlash:legacy}),controller={track,cast};
  const canvas=el('arena'),ctx=canvas.getContext('2d'),film=el('film'),reference=el('reference');
  if(params.has('embedded'))document.body.classList.add('embedded');
  if(study){canvas.height=540;document.querySelector('.study-controls').hidden=false;el('newTitle').textContent='天照 · 独立 3D 黑炎';}
  if(initial)el('newTitle').textContent+=' · 首版对照';
  if(mobile)el('newTitle').textContent+=' · 旧手游黑红版';
  if(['reference','side','reverse'].includes(params.get('camera')))el('camera').value=params.get('camera');
  for(const source of AmaterasuData){reference.add(new Option(source.title,source.id));
    const block=document.createElement('div'),p=document.createElement('p'),cards=document.createElement('div');cards.className='cards';
    for(const [title,url] of [[source.title+' · 来源页',source.source],['完整 GIF',source.native],['完整录像',source.film]]){
      const a=document.createElement('a');a.href=url;a.target='_blank';a.rel='noopener';a.textContent=title;p.append(a,document.createTextNode(' · '));
    }
    p.append(document.createTextNode(source.frames+' 帧，原生 '+source.duration.toFixed(2)+' 秒，'+source.width+'×'+source.height));
    for(const card of source.cards){const a=document.createElement('a'),img=new Image();a.href=card.file;a.target='_blank';img.src=a.href;img.alt=card.label;img.loading='lazy';a.append(img,document.createTextNode(card.time.toFixed(3)+' s · '+card.label));cards.append(a);}
    block.append(p,cards);el('sources').append(block);
  }
  if(AmaterasuData.some(s=>s.id===params.get('reference')))reference.value=params.get('reference');
  const actors={},scene={...model.layout,stage(c){c.drawImage(actors.stage,0,0,960,400);},fighterFrame(role,pose){return actors[role+'-'+pose];}};
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  let renderer,at=0,playing=false,baseTime=0,baseAt=0,speed=1,frame=0,ready=false,referenceReady=false,ticket=0,native=false;
  function refClock(t){
    const source=AmaterasuData.find(s=>s.id===reference.value);
    const points=source.anchors||(reference.value==='quick'?[[0,.2],[.45,.55],[.72,.86],[.86,1.06],[.88,1.12],[.96,1.32],[1.20,1.59],[1.65,1.9],[2.65,2.75],[3.25,3.2],[4.6,5.64]]:
      [[0,0],[.45,.7],[.72,.99],[.86,1.12],[.88,1.19],[.96,1.32],[1.20,1.59],[1.65,1.8],[2.65,2.65],[3.25,3.3],[4.6,4.4]]);
    let i=1;while(i<points.length-1&&t>points[i][0])i++;const [a,x]=points[i-1],[b,y]=points[i];
    return {time:x+(y-x)*clamp((t-a)/(b-a),0,1),rate:(y-x)/(b-a)};
  }
  function paint(){if(!ready)return;
    renderer.draw(ctx,at,el('camera').value);const sample=cast.sample(at),ref=refClock(at),run=playing&&referenceReady&&!native&&ref.rate>0;
    if(referenceReady&&!native){if(Math.abs(film.currentTime-ref.time)>(run?.09:.003))film.currentTime=ref.time;
      if(run){film.playbackRate=clamp(speed*ref.rate,.0625,16);film.play().catch(()=>{});}else film.pause();}
    el('scrub').value=at;el('target').value=track.at(at).x;el('clock').textContent=at.toFixed(3)+' / '+model.duration.toFixed(3)+' s';
    const source=AmaterasuData.find(s=>s.id===reference.value);
    el('refTime').textContent=native?'完整原参考 · 独立时间轴':'原参考 '+ref.time.toFixed(3)+' s · '+(source.clockNote||'按黑炎阶段对齐');
    el('state').textContent=at<sample.igniteAt?'目标处起燃，无飞行弹道':!sample.active?'燃烧结束，残焰退场':
      sample.flash>.1?'黑炎卷起后爆闪，再转为持续黑炎':at<sample.igniteAt+.14?'目标处卷起黑炎，火体快速拉高':
      at<sample.releaseAt?(legacy?'旧版黑红火柱对照':'黑炎贴身包裹，灰暗火舌向上拉长和断开，前后层按场景深度遮挡'):'主焰向上破散，地面残焰延后消退';
  }
  function pause(){playing=false;cancelAnimationFrame(frame);if(!native)film.pause();el('play').textContent='播放';}
  function seek(t){pause();at=clamp(t,0,model.duration);paint();}
  function tick(now){if(!playing)return;at=Math.min(model.duration,baseAt+(now-baseTime)*.001*speed);if(at>=model.duration)pause();paint();if(playing)frame=requestAnimationFrame(tick);}
  function play(){if(!ready)return;if(at>=model.duration)at=0;baseAt=at;baseTime=performance.now();playing=true;el('play').textContent='暂停';tick(baseTime);}
  el('play').onclick=()=>playing?pause():play();el('replay').onclick=()=>{seek(0);play();};
  el('back').onclick=()=>seek((Math.ceil(at*30-1e-7)-1)/30);el('forth').onclick=()=>seek((Math.floor(at*30+1e-7)+1)/30);
  el('scrub').oninput=e=>seek(Number(e.target.value));el('camera').onchange=paint;
  el('speed').onchange=()=>{const run=playing;pause();speed=Number(el('speed').value);if(run)play();};
  el('target').oninput=e=>{track.set(at,Number(e.target.value));paint();};
  el('stop').onclick=()=>{cast.stop(at);paint();};el('reset').onclick=()=>{track.reset();cast.reset();paint();};
  el('native').onclick=()=>{pause();native=!native;film.controls=native;el('native').textContent=native?'恢复阶段同步':'单独看完整参考';
    if(native){film.currentTime=0;film.playbackRate=1;film.play().catch(()=>{});}else film.pause();paint();};
  async function loadReference(){const mine=++ticket;referenceReady=false;film.pause();
    const source=AmaterasuData.find(s=>s.id===reference.value);el('refNote').textContent=source.note||(source.id==='quick'?
      '主参考：百战鼬二技能划普攻。目标处起燃，黑色外焰包裹暗红内焰，柱身拉高后碎散；伤害文字部分遮挡。':
      '第二参考：百战鼬短按天照。空地起燃，黑炎轮廓较完整；只补充火舌造型、内焰和收尾，不负责目标站位。');
    let url=source.film;if(location.protocol!=='file:'){const response=await fetch(url);if(!response.ok)throw Error('参考 HTTP '+response.status);url=URL.createObjectURL(await response.blob());}
    if(mine!==ticket){if(url.startsWith('blob:'))URL.revokeObjectURL(url);return;}
    const previous=film.src;await new Promise((resolve,reject)=>{film.onloadeddata=resolve;film.onerror=()=>reject(Error('参考解码失败'));film.src=url;});
    if(previous.startsWith('blob:'))URL.revokeObjectURL(previous);if(mine!==ticket)return;referenceReady=true;
    if(native){film.currentTime=0;film.playbackRate=1;film.play().catch(()=>{});}paint();
  }
  reference.onchange=()=>loadReference().catch(e=>el('notice').textContent=e.message);
  for(const phase of model.phases){const b=document.createElement('button');b.textContent=phase.label;b.onclick=()=>seek(phase.time);el('phases').append(b);}
  const task=(async()=>{await Promise.all(['stage','caster-idle','caster-hurt','target-idle','target-hurt'].map(async key=>{const img=new Image();img.src=DragonData.actors[key]||DragonData.actors[key.replace('-hurt','-idle')];await img.decode();actors[key]=img;}));
    await loadReference();renderer=await (initial?AmaterasuInitialEffect:mobile?AmaterasuEffect:AmaterasuVolumeEffect).create(study?'study':'arena',scene,controller);ready=true;paint();
    if(!params.has('paused')&&!matchMedia('(prefers-reduced-motion: reduce)').matches)play();
  })().catch(e=>{el('notice').textContent='载入失败。'+e.message;throw e;});
  window.AmaterasuPreview={ready:task,seek,play,pause,controller,get duration(){return model.duration;},get time(){return at;}};
})();
