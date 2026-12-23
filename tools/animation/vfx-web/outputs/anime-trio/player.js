(() => {
  'use strict';
  const el=id=>document.getElementById(id),params=new URLSearchParams(location.search),id=params.get('fx')||'bijuu',study=params.get('view')==='study';
  const effect=window.AnimeTrioEffects?.[id],sources=window.AnimeTrioData?.[id]||[];
  const canvas=el('arena'),ctx=canvas.getContext('2d'),film=el('film'),actors={},reference=el('reference');
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  if(params.has('embedded'))document.body.classList.add('embedded');
  if(study){canvas.height=540;el('camera-control').hidden=false;}
  if(params.has('camera'))el('camera').value=params.get('camera');
  let points=[{time:0,x:749}],revision=0;
  const settings={casterX:245,targetX:749,ground:318,outcome:'hit',stopAt:Infinity,targetAt(time){let x=points[0].x;for(const point of points){if(point.time>time)break;x=point.x;}return{x,ground:this.ground,z:18};}};
  const scene={casterX:245,targetX:749,ground:318,stage(c){c.drawImage(actors.stage,0,0,960,400);},fighterFrame(role,pose){
    const artwork=role==='caster'?settings.artwork?.['caster-'+pose]:null;
    if(artwork)return artwork;
    const key=role==='caster'&&effect.normalCaster?'normal-'+pose:role+'-'+pose;
    if(!actors[key])throw Error('未提供角色姿态：'+key);return actors[key];
  }};
  let renderer,at=0,playing=false,speed=1,baseAt=0,baseTime=0,frame=0,ready=false,referenceReady=false,native=false,ticket=0,objectURL;
  function stageState(time,scene){return {casterPose:'idle',targetPose:'idle',targetX:settings.targetAt(time).x,characterLight:1,targetLight:1,ambience:1,lightTint:[1,1,1],cameraOffset:[0,0],depthFloorFar:1200,...effect.sample(time,settings),clock:time,scene};}
  let activeSource;
  function sourceAt(time){
    return sources.find(s=>s.id===reference.value)
      || sources.find(s=>s.useFor&&time>=s.useFor[0]&&time<s.useFor[1])
      || (time>=effect.duration?sources.find(s=>s.useFor?.[1]===effect.duration):null)
      || sources[0];
  }
  function refClock(time,source){
    const points=source.anchors;
    if(!Array.isArray(points)||points.length<2)throw Error('参考缺少阶段时码：'+source.id);
    let i=1;while(i<points.length-1&&time>points[i][0])i++;
    const [a,x]=points[i-1],[b,y]=points[i],rate=b>a?(y-x)/(b-a):0;
    return {time:clamp(x+(y-x)*clamp((time-a)/(b-a||1),0,1),0,source.duration-.001),rate:time<a||time>=points.at(-1)[0]?0:rate};
  }
  function paint(){if(!ready)return;settings.targetX=settings.targetAt(at).x;
    const image=renderer.draw(at,{x:settings.casterX,y:settings.ground},{scene,camera:el('camera').value,sceneKey:revision});
    if(!image)throw Error('三维渲染上下文已丢失');ctx.drawImage(image,0,0);
    const source=native?activeSource:sourceAt(at);
    if(source!==activeSource)loadReference(source).catch(showReferenceError);
    const state=effect.sample(at,settings),ref=refClock(at,source),run=playing&&referenceReady&&!native&&ref.rate>0;
    if(referenceReady&&!native){if(Math.abs(film.currentTime-ref.time)>(run?.09:.003))film.currentTime=ref.time;
      if(run){film.playbackRate=clamp(speed*ref.rate,.0625,16);film.play().catch(()=>{});}else film.pause();}
    el('scrub').value=at;el('target').value=settings.targetX;el('clock').textContent=at.toFixed(3)+' / '+effect.duration.toFixed(3)+' s';
    el('state').textContent=state.state||state.note||[...effect.phases].reverse().find(p=>p.time<=at)?.label||'准备';
    el('refTime').textContent=!referenceReady?'正在加载 '+source.title:native?'完整原参考 · 独立时间轴':'原片 '+ref.time.toFixed(3)+' s · '+(source.clockNote||'按默认演出阶段对齐，缺失段停帧');
  }
  function pause(){playing=false;cancelAnimationFrame(frame);if(!native)film.pause();el('play').textContent='播放';}
  function seek(time){pause();at=clamp(time,0,effect.duration);paint();}
  function tick(now){if(!playing)return;at=Math.min(effect.duration,baseAt+(now-baseTime)*.001*speed);if(at>=effect.duration)pause();paint();if(playing)frame=requestAnimationFrame(tick);}
  function play(){if(!ready)return;if(at>=effect.duration)at=0;baseAt=at;baseTime=performance.now();playing=true;el('play').textContent='暂停';tick(baseTime);}
  function move(x){x=clamp(x,390,835);points=points.filter(p=>p.time<at);if(!points.length&&at>0)points.push({time:0,x:749});points.push({time:at,x});revision++;paint();}
  function reset(){points=[{time:0,x:749}];settings.stopAt=Infinity;settings.outcome='hit';el('outcome').value='hit';revision++;paint();}
  el('play').onclick=()=>playing?pause():play();el('replay').onclick=()=>{seek(0);play();};
  el('back').onclick=()=>seek((Math.ceil(at*30-1e-7)-1)/30);el('forth').onclick=()=>seek((Math.floor(at*30+1e-7)+1)/30);
  el('scrub').oninput=e=>seek(Number(e.target.value));el('camera').onchange=paint;
  el('speed').onchange=()=>{const run=playing;pause();speed=Number(el('speed').value);if(run)play();};
  el('target').oninput=e=>move(Number(e.target.value));el('near').onclick=()=>{seek(0);move(410);};el('far').onclick=()=>{seek(0);move(825);};
  el('outcome').onchange=e=>{settings.outcome=e.target.value;revision++;paint();};
  el('stop').onclick=()=>{settings.stopAt=Math.min(settings.stopAt,at);revision++;paint();};el('reset').onclick=reset;
  el('native').onclick=()=>{pause();native=!native;film.controls=native;el('native').textContent=native?'恢复阶段同步':'单独看完整参考';if(native){film.currentTime=0;film.playbackRate=1;film.play().catch(()=>{});}paint();};
  const showReferenceError=error=>{el('notice').textContent=error.message;};
  let cancelDecode;
  async function loadReference(source){const mine=++ticket;cancelDecode?.();activeSource=source;referenceReady=false;film.pause();film.style.visibility='hidden';
    el('notice').textContent='';el('refNote').textContent=source.title+' · '+(source.note||'');
    let url=source.film;if(location.protocol!=='file:'){const response=await fetch(url);if(!response.ok)throw Error('参考 HTTP '+response.status);url=URL.createObjectURL(await response.blob());}
    if(mine!==ticket){if(url.startsWith('blob:'))URL.revokeObjectURL(url);return;}
    const previous=objectURL;
    try{
      await new Promise((resolve,reject)=>{
        const clean=()=>{film.onloadeddata=null;film.onerror=null;cancelDecode=null;};
        cancelDecode=()=>{clean();resolve();};
        film.onloadeddata=()=>{clean();resolve();};
        film.onerror=()=>{clean();reject(Error('参考解码失败：'+source.title));};
        film.src=url;
      });
    }catch(error){if(url.startsWith('blob:'))URL.revokeObjectURL(url);throw error;}
    if(mine!==ticket){if(url.startsWith('blob:'))URL.revokeObjectURL(url);return;}
    if(previous)URL.revokeObjectURL(previous);objectURL=url.startsWith('blob:')?url:undefined;if(mine!==ticket)return;
    referenceReady=true;film.style.visibility='';if(native){film.currentTime=0;film.playbackRate=1;film.play().catch(()=>{});}paint();
  }
  reference.onchange=()=>{const source=sourceAt(at);if(source!==activeSource||!referenceReady)loadReference(source).catch(showReferenceError);else paint();};
  const task=(async()=>{
    if(!effect)throw Error('未发布该项特效：'+id);if(!sources.length)throw Error('未提供该项实际参考：'+id);
    document.title=effect.title+' · 整体对照';el('title').textContent=effect.title;el('newTitle').textContent=effect.title+(study?' · 独立 3D':' · 2D 完整擂台');
    el('style-reference').hidden=id!=='bijuu';
    el('scrub').max=effect.duration;el('outcome-control').hidden=id==='kaioken';el('stop').hidden=id!=='kaioken';
    for(const phase of effect.phases){const button=document.createElement('button');button.textContent=phase.label;button.onclick=()=>seek(phase.time);el('phases').append(button);}
    if(sources.length>1&&sources.some(s=>s.useFor))reference.add(new Option('按阶段选择原片','auto'));
    for(const source of sources){reference.add(new Option(source.title,source.id));const block=document.createElement('section'),title=document.createElement('p'),cards=document.createElement('div');cards.className='cards';
      for(const [name,url]of[[source.title+' · 来源页',source.source],['完整 GIF',source.native],['完整录像',source.film]]){if(!url)continue;const a=document.createElement('a');a.href=url;a.target='_blank';a.rel='noopener';a.textContent=name;title.append(a,document.createTextNode(' · '));}
      title.append(document.createTextNode(source.frames+' 帧 · '+source.duration.toFixed(3)+' s · '+source.width+'×'+source.height));
      for(const card of source.cards){const a=document.createElement('a'),image=new Image();a.href=card.file;a.target='_blank';image.src=card.file;image.alt=card.label;image.loading='lazy';a.append(image,document.createTextNode(card.time.toFixed(3)+' s · '+card.label));cards.append(a);}
      block.append(title,cards);el('sources').append(block);
    }
    if(sources.some(s=>s.id===params.get('reference')))reference.value=params.get('reference');
    const keys=['stage','target-idle','target-hurt',...(effect.normalCaster?['idle','charge','drive','fire','gather','recover','tense'].map(p=>'normal-'+p):['caster-idle'])];
    await Promise.all(keys.map(async key=>{if(!DragonData.actors[key])throw Error('角色素材缺失：'+key);const image=new Image();image.src=DragonData.actors[key];await image.decode();actors[key]=image;}));
    settings.artwork=Object.fromEntries(await Promise.all(Object.entries(window.AnimeTrioArtwork?.[id]||{}).map(async ([name,url])=>{
      const image=new Image();
      image.src=url;
      await image.decode();
      return [name,image];
    })));
    await loadReference(sourceAt(0));const glCanvas=document.createElement('canvas');glCanvas.width=canvas.width;glCanvas.height=canvas.height;
    const factory=(gl,compile)=>study?createAnimeTrioStudyStage(gl,compile,stageState):createDragonArenaStage(gl,compile,stageState,null);
    renderer=DragonBeamVolume.createStudy(glCanvas,factory,(gl,compile)=>{const draw=effect.create(gl,compile,settings);return (_age,stage,hidden,depth)=>draw(stage.clock,stage,hidden,depth);},true);
    if(!renderer)throw Error('WebGL 2 无法初始化');ready=true;paint();
    if(!params.has('paused')&&!matchMedia('(prefers-reduced-motion: reduce)').matches)play();
  })().catch(error=>{el('notice').textContent='载入失败。'+error.message;throw error;});
  window.AnimeTrioPreview={ready:task,seek,play,pause,move,reset,settings,get duration(){return effect?.duration;},get time(){return at;}};
})();
