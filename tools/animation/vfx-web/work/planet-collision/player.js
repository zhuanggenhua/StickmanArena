(() => {
  'use strict';
  const el=id=>document.getElementById(id),params=new URLSearchParams(location.search);
  const mode=['arena','study','story'].includes(params.get('view'))?params.get('view'):'story',fx=PlanetCollision;
  const meteor=fx.kind==='meteor';
  const canvas=el('arena'),context=canvas.getContext('2d'),film=el('film');
  const reference=el('reference');let referenceReady=false,referenceLoad=0;
  if(meteor){
    document.title='陨石术 · 整体对照';document.querySelector('h1').textContent='陨石术';
    reference.innerHTML='<option value="meteor">落地与碎裂 · 失落的方舟 Doomsday</option><option value="zhongli">第二参考 · 原神天星的下落体积</option>';
    el('scrub').max=fx.duration;
  }
  if(!fx.giant){
    reference.value='collision';
    el('newTitle').textContent='火星撞地球 · 上一版小天体';
    document.querySelector('.sources .status').textContent='上一版小天体候选，保留原半径、接近路径和脚下冲击时序，供与巨物局部版比较。';
  }
  if(params.has('embedded'))document.body.classList.add('embedded');
  if(mode==='study'){canvas.height=540;document.querySelector('.study-controls').hidden=false;el('newTitle').textContent='火星撞地球 · 独立 3D';}
  if(mode==='story')el('newTitle').textContent='火星撞地球 · 远景交代 → 战场波及';
  if(fx.giant){
    if(fx.central&&mode==='arena')el('newTitle').textContent='火星撞地球 · 中央下砸';
    document.querySelector('.sources .status').textContent=fx.central?
      '中央下砸版 · 火星从画面上方中轴垂直落下，撞击在玩家活动区后方发生。地球是脚下的环境，场内承受从远处传来的冲击；人物按各自距离受波及。版本菜单保留右侧版对比。':
      '右侧对照版 · 火星从右上方压近，在场外撞向地球，冲击从右侧扫入战场；双方先后承受同向冲击。';
  }
  if(meteor){
    el('newTitle').textContent='陨石术 · '+(mode==='study'?'独立 3D':mode==='story'?'远景 → 陨石触地崩裂':'完整擂台');
    el('camera').options[2].textContent='全程轨迹检查';
    document.querySelector('.sources').innerHTML='<p class="status">单颗火陨从上方坠落，触地后实体分裂成不规则岩块，热气、碎屑和冲击由同一落点外扩。横版沿用原擂台机位与角色。右侧参考可切换；旧行星版保留在版本菜单。</p><p><a href="https://tenor.com/view/lost-ark-doomsday-magic-meteor-lalithi-gif-26470438" target="_blank" rel="noopener">落地与碎裂 · Tenor 来源页</a> · <a href="planet-collision/reference/meteor-lostark.mp4" target="_blank">完整原参考（含字幕，4.723 秒）</a></p><div class="cards" id="meteorCards"></div><p><a href="https://tenor.com/view/zhongli-zhong-li-meteor-geo-gif-19083433" target="_blank" rel="noopener">第二参考 · 原神天星来源页</a> · <a href="planet-collision/reference/meteor-zhongli.mp4" target="_blank">完整原参考（2.4 秒）</a></p><div class="cards" id="zhongliCards"></div>';
  }
  const actors={};
  const scene={...fx.layout,
    stage(ctx){ctx.drawImage(actors.stage,0,0,960,400);},
    fighterFrame(role,pose){return actors[(role==='caster'?'caster':'target')+'-'+pose];},
  };
  const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
  let renderer,at=0,playing=false,baseTime=0,baseAt=0,speed=1,frame=0,ready=false;
  function refClock(t){
    if(meteor){
      const points=reference.value==='meteor'?[[0,.4],[.92,.9],[fx.contact,1.55],[fx.contact+.2,1.9],[fx.contact+.7,2.6],[fx.contact+1.2,3.1],[fx.contact+2.4,3.8],[fx.duration,4.65]]:
        [[0,0],[.92,.5],[fx.contact,1.48],[fx.contact+.25,1.75],[fx.contact+.8,2.2],[fx.duration,2.333]];
      let i=1;while(i<points.length-1&&t>points[i][0])i++;
      const [a,x]=points[i-1],[b,y]=points[i];return {time:x+(y-x)*clamp((t-a)/(b-a),0,1),rate:(y-x)/(b-a)};
    }
    if(reference.value==='asura')return {time:1.+Math.min(t/fx.contact,1)*2.,rate:t<fx.contact?2./fx.contact:0};
    const points=[[0,0],[fx.contact,0],[fx.contact+.17,.4],[fx.contact+.5,1.1],[fx.contact+1.16,2.1],[fx.duration,2.1]];
    let i=1;while(i<points.length-1&&t>points[i][0])i++;
    const [a,x]=points[i-1],[b,y]=points[i];return {time:x+(y-x)*clamp((t-a)/(b-a),0,1),rate:(y-x)/(b-a)};
  }
  function paint(){
    if(!ready)return;
    renderer.draw(context,at,el('camera').value);
    const ref=refClock(at),run=playing&&referenceReady&&ref.rate>0;
    if(referenceReady&&Math.abs(film.currentTime-ref.time)>(run?.1:.003))film.currentTime=ref.time;
    if(run){film.playbackRate=clamp(speed*ref.rate,.0625,16);film.play().catch(()=>{});}else film.pause();
    el('scrub').value=at;
    el('clock').textContent=at.toFixed(3)+' / '+fx.duration.toFixed(3)+' s';
    el('refTime').textContent=(meteor?(reference.value==='meteor'?'Doomsday 原参考 ':'天星第二参考 '):reference.value==='asura'?'尺度参考 ':'碰撞参考 ')+ref.time.toFixed(3)+' s';
    let status;
    const first=Math.min(...fx.arrivals),last=Math.max(...fx.arrivals);
    if(mode==='story')el('newTitle').textContent=(meteor?'陨石术':'火星撞地球')+' · '+fx.shotAt(at).label;
    if(meteor){
      if(mode==='story'&&fx.shotAt(at).kind==='wide')status='远景交代同一颗火陨与拖焰；场内沿用固定横版镜头';
      else if(at<fx.contact)status='完整岩体带焰下坠，首次触地前不分裂';
      else if(at<fx.contact+.14)status='触地爆闪，底部受压并开始崩裂';
      else if(at<fx.contact+.8)status='实体分成 '+fx.fracture.pieces+' 块不规则岩块，沿落点向上和向外抛出';
      else if(at<fx.contact+1.8)status='岩块受重力回落，火焰、碎屑与尘浪分批退场';
      else status=at<5.1?'焦坑与余火逐渐熄灭':'余烬退场';
    }
    else if(mode==='story'&&fx.shotAt(at).kind==='wide')status='远景分镜：地球是战场所在的环境，火星由外部压近';
    else if(at<fx.contact)status=fx.central?'火星沿中央垂直压近，双方尚未受冲击':fx.giant?'战场上空只见火星的局部，双方尚未受冲击':'天体接近，双方尚未受冲击';
    else if(at<first)status=fx.giant?'撞击发生在场外，冲击正向战场传来':'接触处起爆，冲击向场地传播';
    else if(at<last)status=at>=fx.arrivals[1]?'右侧先受到场外冲击':'左侧先受到场外冲击';
    else status=at<last+.45?(fx.central?'远处冲击扫过双方':fx.giant?'冲击扫过双方，同向受冲击':'双方已受冲击，天体壳层解体'):'余尘与碎片退场';
    if(el('state').textContent!==status)el('state').textContent=status;
  }
  function pause(){playing=false;cancelAnimationFrame(frame);film.pause();el('play').textContent='播放';}
  function seek(time){pause();at=clamp(time,0,fx.duration);paint();}
  function tick(now){if(!playing)return;at=Math.min(fx.duration,baseAt+Math.max(0,now-baseTime)*.001*speed);if(at>=fx.duration)pause();paint();if(playing)frame=requestAnimationFrame(tick);}
  function play(){if(!ready)return;if(at>=fx.duration)at=0;baseAt=at;baseTime=performance.now();playing=true;el('play').textContent='暂停';tick(baseTime);}
  el('play').onclick=()=>playing?pause():play();el('replay').onclick=()=>{seek(0);play();};
  el('back').onclick=()=>seek((Math.ceil(at*30-1e-7)-1)/30);el('forth').onclick=()=>seek((Math.floor(at*30+1e-7)+1)/30);
  el('scrub').oninput=event=>seek(Number(event.target.value));
  el('speed').onchange=()=>{const was=playing;pause();speed=Number(el('speed').value);if(was)play();};
  el('camera').onchange=paint;
  async function loadReference(){
    const ticket=++referenceLoad;referenceReady=false;film.pause();
    const asura=reference.value==='asura';
    el('refNote').textContent=meteor?(reference.value==='meteor'?'《失落的方舟》Doomsday 实机 GIF，保留字幕与完整画幅。1.4 秒仍是实体岩体；1.7–2.3 秒触地爆发；3.1 秒可辨大小不一的飞散岩块，3.8 秒回落成余火。参考为斜俯视，左侧按横版重排；首触约在 1.4–1.7 秒之间，以 1.55 秒估计对齐。':'第二参考：《原神》钟离天星。0.5–1.2 秒可辨完整天体下落、出画与体积；1.6 秒爆闪，2.2 秒地面冲击。只借下落尺度、快慢与光照，不沿用规则方块造型。'):
      asura?'《阿修罗之怒》巨指压下：只参考巨物相对人物的尺度、局部曲率和近地遮挡。1.0–3.0 秒对应压近阶段；天体接触后停在压近末帧，不把巨指演出当成天体解体。可单独播放完整参考。':'天体碰撞参考：接触面先熔亮，再沿接触弧面喷出热物质。负责熔融与解体，不负责当前游戏机位和尺度。';
    let source='planet-collision/reference/'+(meteor?(reference.value==='meteor'?'meteor-lostark.mp4':'meteor-zhongli.mp4'):asura?'asura-wyzen-scale.mp4':'collision.mp4');
    if(location.protocol!=='file:'){
      const response=await fetch(source);if(!response.ok)throw Error('参考录像 HTTP '+response.status);
      source=URL.createObjectURL(await response.blob());
    }
    if(ticket!==referenceLoad){if(source.startsWith('blob:'))URL.revokeObjectURL(source);return;}
    const previous=film.src;
    const data=new Promise((resolve,reject)=>{film.onloadeddata=resolve;film.onerror=()=>reject(Error('参考录像解码失败'));});
    film.src=source;await data;if(ticket!==referenceLoad)return;
    if(previous.startsWith('blob:'))URL.revokeObjectURL(previous);
    referenceReady=true;paint();
  }
  reference.onchange=()=>loadReference().catch(error=>el('notice').textContent=error.message);
  const navigation=mode==='story'?[...fx.shots,...fx.phases.filter(phase=>phase.time>=fx.contact)]:fx.phases;
  for(const phase of navigation){const b=document.createElement('button');b.textContent=phase.label;b.onclick=()=>seek(phase.time);el('phases').append(b);}
  if(!meteor)for(const [t,label] of [[0,'首次接触前'],[.4,'接触弧面熔亮'],[.7,'熔融物外扩'],[1.1,'沿弧面喷射'],[1.6,'物质持续甩出']]){
    const link=document.createElement('a'),img=new Image();link.href='planet-collision/reference/collision-'+String(Math.round(t*10)).padStart(2,'0')+'.png';link.target='_blank';img.src=link.href;img.alt=label;img.loading='lazy';link.append(img,document.createTextNode(t.toFixed(1)+' s · '+label));el('cards').append(link);
  }
  if(!meteor)for(const [i,t,label] of [[0,1,'巨指压近，边界出画'],[1,2,'宽阔表面与远处山线'],[2,3,'局部曲率与压迫'],[3,10,'近地承压']]){
    const link=document.createElement('a'),img=new Image();link.href='planet-collision/reference/asura-scale-'+i+'.png';link.target='_blank';img.src=link.href;img.alt=label;img.loading='lazy';link.append(img,document.createTextNode('阿修罗 '+t.toFixed(1)+' s · '+label));el('asuraCards').append(link);
  }
  if(meteor)for(const [name,id,frames] of [
    ['lostark','meteorCards',[[1.0,'上方来物（字幕遮挡）'],[1.4,'完整岩体临近地面'],[1.7,'触地爆闪'],[1.9,'向外喷裂'],[2.3,'爆发峰值'],[3.1,'不规则岩块外抛'],[3.8,'余火与回落']]],
    ['zhongli','zhongliCards',[[.5,'整体下落'],[.9,'压近角色'],[1.2,'大部出画'],[1.6,'接触爆闪'],[2.2,'地面冲击']]]
  ])for(const [t,label] of frames){
    const link=document.createElement('a'),img=new Image();link.href='planet-collision/reference/meteor-'+name+'-'+String(Math.round(t*10)).padStart(2,'0')+'.png';
    link.target='_blank';img.src=link.href;img.alt=label;img.loading='lazy';link.append(img,document.createTextNode(t.toFixed(1)+' s · '+label));el(id).append(link);
  }
  const task=(async()=>{
    await Promise.all(['stage','caster-idle','caster-hurt','target-idle','target-hurt'].map(async key=>{
      const img=new Image();img.src=DragonData.actors[key]||DragonData.actors[key.replace('-hurt','-idle')];await img.decode();actors[key]=img;
    }));
    await loadReference();
    renderer=await fx.create(mode,scene);ready=true;paint();
    if(!params.has('paused')&&!matchMedia('(prefers-reduced-motion: reduce)').matches)play();
  })().catch(error=>{el('notice').textContent='载入失败。'+error.message;throw error;});
  window.PlanetPreview={ready:task,seek,play,pause,get time(){return at;},get duration(){return fx.duration;}};
})();
