(async function () {
  "use strict";
  const $ = id => document.getElementById(id);
  const key = new URLSearchParams(location.search).get("id") || "000";
  const move = window.remainingMoves[key];
  if(["003","113","120","121"].includes(key))$("effect-renderer").hidden=false;
  if(key==="003" && window.chargeFX.zero){
    move.rule="脚下白闪上挑，交错风刃撑开白色气焰，保持时中心透空，松开后碎散。";
    move.motionInfo="沿用网页结印占位动作，参考右下 Ki Charge 教学的蓄气特效。";
  }
  if(key==="110"){
    $("effect-renderer").hidden=false;
    $("effect-renderer").textContent="WebGL 2 · 前后烟层与木替身";
  }
  if(key==="040"){
    const fx=window.sunFX;
    $("effect-renderer").hidden=false;
    $("effect-renderer").textContent=fx?"WebGL 2 · 金色剑光":"旧版 · 线性剑光";
    if(fx){
      for(const [k,title] of Object.entries({aura:"聚光",ray:"剑光",burst:"命中",motes:"粒子"})){
        const label=document.createElement("label"),box=document.createElement("input");
        box.type="checkbox";box.checked=true;box.dataset.fxLayer=k;
        box.onchange=()=>{fx.hidden[box.checked?"delete":"add"](k);$("seek").dispatchEvent(new Event("input"))};
        label.append(box,document.createTextNode(title));document.querySelector(".scene-controls").append(label);
      }
    }else move.rule="旧版对照，沿用固定时刻。";
  }
  let duration=move.duration??4;
  const fps=move.reviewFps??move.fps??30;
  $("seek").max=Math.round(duration*fps);
  if(["112","113"].includes(key))document.body.classList.add("sokidan");
  $("actorOnlyLabel").hidden=key!=="113";
  const asset = path => "remaining/" + path + "?v=" + window.remainingRevision;
  const canvas = $("arena"), ctx = canvas.getContext("2d");
  const original = move.reference;
  document.title = move.name + " · 整场预览";
  $("title").textContent = key + " " + move.name;
  $("original").href = asset(original.url);
  if(original.detail){
    $("detail").hidden=false;
    $("detail").href=asset(move.group+"-refs/"+original.detail);
  }
  $("rule").textContent = move.rule;
  if(move.previewStatus){$("review-status").hidden=false;$("review-status").textContent=move.previewStatus;}
  if(move.motionInfo){$("motion-info").hidden=false;$("motion-info").textContent=move.motionInfo;}
  if(move.motionOriginal){$("motion-original").hidden=false;$("motion-original").href=asset(move.motionOriginal);}

  const modes = {
    "000":"hit block miss","002":"block miss","012":"hit block miss","013":"hit miss",
    "020":"hit miss","021":"hit block miss","022":"hit block miss","023":"hit block miss",
    "032":"hit miss","040":"hit block miss","041":"hit block miss",
    "112":"hit block miss","113":"hit block miss","120":"hit block miss","121":"hit block miss","133":"hit miss"
  };
  const options = (modes[key]||"hit").split(" ");
  for(const value of options){
    const label = key==="121"?'复制后'+({hit:'命中',block:'格挡',miss:'落空'})[value]:key==="120"?({hit:"照射＋旧命中动作",block:"照射＋旧格挡动作",miss:"照射＋旧闪避动作"})[value]:key==="112"&&value==="miss"?"丢失目标":key==="013"&&value==="hit"?"折返命中":key==="032"&&value==="hit"?"触发":({hit:"命中",block:"格挡",miss:"落空"})[value];
    $("mode").add(new Option(label,value));
  }
  $("modeLabel").hidden=options.length<2;
  $("motionLabel").hidden=key!=="112";
  async function image(path) {
    const im=new Image(); im.src=asset(path); await im.decode(); return im;
  }
  try {
    await new Promise((resolve,reject)=>{
      const script=document.createElement("script");
      script.src=asset(move.group+".js");script.onload=resolve;
      script.onerror=()=>reject(new Error(script.src));document.head.append(script);
    });
    await window[move.group+"Ready"];
    if (key==="113" && window.kiLayerFX?.enabled) {
      const panel=document.createElement('details');
      const heading=document.createElement('summary');
      heading.textContent='特效分层';
      panel.append(heading);
      const controls=document.createElement('div');
      controls.className='controls';
      for(const [id,label] of Object.entries({projectile:'飞行弹体',muzzle:'掌前闪光',core:'命中亮核',shellBack:'后侧冲击片',shellFront:'前侧冲击片',splash:'溅射高光',smoke:'烟屑',sparks:'余烬粒子'})){
        if(id==='splash'&&!window.kiLayerFX.atlasEnabled)continue;
        const item=document.createElement('label'), input=document.createElement('input');
        input.type='checkbox';input.checked=true;input.dataset.fxLayer=id;
        input.addEventListener('change',()=>{
          if(input.checked)window.kiLayerFX.hidden.delete(id);
          else window.kiLayerFX.hidden.add(id);
          document.getElementById('seek').dispatchEvent(new Event('input'));
        });
        item.append(input,document.createTextNode(label));controls.append(item);
      }
      panel.append(controls);document.querySelector('header').append(panel);
    }
    if(key==="120"){
      const panel=document.createElement('details'),heading=document.createElement('summary');
      heading.textContent='特效分层';panel.append(heading);
      const controls=document.createElement('div');controls.className='controls';
      for(const [id,label] of Object.entries({face:'脸部亮源',rays:'径向光束',veil:'全屏曝光'})){
        const item=document.createElement('label'),input=document.createElement('input');
        input.type='checkbox';input.checked=true;input.dataset.fxLayer=id;
        input.onchange=()=>{window.solarFlareFX.hidden[input.checked?'delete':'add'](id);$('seek').dispatchEvent(new Event('input'));};
        item.append(input,document.createTextNode(label));controls.append(item);
      }
      panel.append(controls);document.querySelector('header').append(panel);
    }
    if(key==="122"){
      $("effect-renderer").hidden=false;
      $("effect-renderer").textContent="WebGL 2 · 气流与角色投影";
      const controls=document.querySelector(".scene-controls");
      for(const [layer,name] of Object.entries({air:"上升气流",skim:"地面扬风",shadow:"投影",shot:"来袭演示"})){
        const label=document.createElement("label"),box=document.createElement("input");
        box.type="checkbox";box.checked=!window.flightFX.hidden.has(layer);box.dataset.fxLayer=layer;
        box.onchange=()=>{
          window.flightFX.hidden[box.checked?"delete":"add"](layer);
          $("seek").dispatchEvent(new Event("input"));
        };
        label.append(box,document.createTextNode(name));controls.append(label);
      }
    }
    if(key==='003'||key==='121'){
      const charge=key==='003',fx=charge?window.chargeFX:window.sharinganFX;
      if(charge)$('effect-renderer').textContent=fx.renderer;
      if(charge&&fx.study){
        $('distance').parentElement.hidden=true;
        canvas.previousElementSibling.textContent='独立 3D · 透视机位';
        const orbit=document.createElement('label');
        orbit.innerHTML='绕场角度 <input type="range" min="-180" max="180" value="32"> <output>32°</output>';
        orbit.querySelector('input').oninput=e=>{
          fx.yaw=Number(e.target.value);
          orbit.querySelector('output').textContent=fx.yaw+'°';
          render();
        };
        document.querySelector('header .controls').append(orbit);
      }
      const panel=document.createElement('details'),heading=document.createElement('summary');
      heading.textContent='特效分层';panel.append(heading);
      const controls=document.createElement('div');controls.className='controls';
      for(const [id,label] of Object.entries(charge?{rear:'后层气焰',front:'前层气焰',light:'环境映光',wind:'起势风带',sparks:'上升粒子'}:{closeup:'眼部近景',echo:'近景轮廓叠影',grade:'淡入透明度渐变',iris:'旋转瞳纹',glow:'瞳纹辉光',flash:'后段白曝与红闪',source:'对手气波示例',replay:'复制后的同款气波'})){
        const item=document.createElement('label'),input=document.createElement('input');
        input.type='checkbox';input.checked=true;input.dataset.fxLayer=id;
        input.onchange=()=>{fx.hidden[input.checked?'delete':'add'](id);$('seek').dispatchEvent(new Event('input'));};
        item.append(input,document.createTextNode(label));controls.append(item);
      }
      panel.append(controls);document.querySelector('header').append(panel);
    }
    const drawnPoses=new Set(["jump","run-a","run-b","ki-gather","ki-cast","ki-guide-up","ki-guide-down"]);
    const names=["stage","idle","charge","attack","hurt",...drawnPoses,"gold-idle","gold-charge","gold-attack"];
    const actors=Object.fromEntries(await Promise.all(names.map(async name=>[name,await image(drawnPoses.has(name)?"art/"+name+".webp":name+".webp")])));
    // The embedded comparison already owns the synchronized reference pane.
    // Keep the standalone study intact, including all of its original frames.
    const arenaOnly=(key==='122'||key==='040') && window.parent!==window && new URLSearchParams(location.search).get('arenaOnly')==='1';
    const references=arenaOnly?[]:[{...original,label:"动作源 · 旧工程姿势"},...move.effects,{
      label:"造型基准 · 认可火柴人",frames:[["idle.webp",0]],url:"idle.webp",
      source:"火柴人悟空 · V4 已认可黑发母版",
      note:"本轮沿用黑色剪影、橙色道服、蓝色腰带与护腕。斯巴达状态增加简化的盔、盾和矛。"
    },...(move.reviewRefs??[])];
    await Promise.all(references.map(async ref=>{
      ref.images=await Promise.all(ref.frames.map(([url])=>image(url)));
      ref.total=ref.frames.reduce((duration,frame)=>duration+frame[1],0);
    }));
    if(!arenaOnly && original.followup){
      original.followup.images=await Promise.all(original.followup.frames.map(([url])=>image(url)));
    }
    // Preserve a stable order even when image decoding completes out of order.
    $("reference-kind").replaceChildren(...references.map(ref=>new Option(ref.label)));
    if(!arenaOnly && move.reviewRefs)$("reference-kind").selectedIndex=key==="003" && window.chargeFX.zero ? references.length-1 : (move.defaultReference??references.length-move.reviewRefs.length);
    if(key==="112"){$("timing").value="native";$("target-motion").value="still";}
    if(key==="113")$("timing").value="phase";
    // These two poses are traced to the legacy action sprite, not the newer motion.tres animation.
    const poseSpan={"120":[.32,1.30],"122":[.52,4]}[key];
    const poseSource=!arenaOnly && poseSpan ? await image(move.group+"-refs/"+original.detail) : null;
    const scene={ctx,actors,x:270,y:330,target:680,mode:options[0],targetMotion:key==="112"?"still":"jump",fighter(x,y,pose,opts={}) {
      const frame=actors[(opts.gold?"gold-":"")+pose];
      const bottom=drawnPoses.has(pose)?151.2*367/384:150.78;
      ctx.save();ctx.translate(x,y);ctx.scale(opts.flip?-1:1,1);ctx.globalAlpha*=opts.alpha??1;
      ctx.drawImage(frame,-75.6,-bottom,151.2,151.2);ctx.restore();
      if(opts.flash){
        ctx.save();ctx.translate(x,y);ctx.scale(opts.flip?-1:1,1);ctx.globalAlpha=opts.flash;
        ctx.filter="brightness(0) invert(1)";ctx.drawImage(frame,-75.6,-bottom,151.2,151.2);ctx.restore();
      }
    }};
    const draw={common:window.drawCommon,warrior:window.drawWarrior,anime:window.drawAnime}[move.group];
    let t=0,playing=true,speed=1,last=performance.now(),refIndex=-1;
    // Candidate seconds for each successive source pose. Held defenses keep their guard.
    const poseTimes={
      "000":[0,1.31,1.75],"001":[0,.78,1.84,2],"002":[0,.62,2.31],"003":[0,.55,2.2],
      "010":[0,.42],"011":[0,.38,1.7,2.48],"012":[0,1.05,1.95,2.48],"013":[0,.42],
      "020":[0,.42],"021":[0,1.50,2.02,2.48],"022":[0,.3,1.55],"023":[0,1.40,2.05,2.48],
      "030":[0,.42],"032":[0,.26,.8],"040":[0,1.32,2.48],"041":[0,.42,.95,1.85],
      "042":[0,.7,1.05,1.50],"110":[0,.76,1.16],"112":[0,.4,.6,1.08],
      "113":[0,4/30,13/30,25/30],"120":[0,.32,1.32,2.15],"121":[0,.38,2.45,2.9],
      "122":[0,.52,1.22],"133":[0,.24,.75],"141":[0,.36,1.19,1.43,1.82]
    };
    function render(){
      ctx.drawImage(actors.stage,0,0,960,400);
      ctx.save();draw(scene,key,t);ctx.restore();
      if(key==="113"){
        const renderer=window.kiBlastRenderer;
        if($("effect-renderer").textContent!==renderer)$("effect-renderer").textContent=renderer;
      }
      if(key==="120")$("effect-renderer").textContent=window.solarFlareFX.renderer;
      if(key==='121'){
        $('effect-renderer').textContent=window.sharinganFX.renderer;
      }
      $("seek").value=Math.round(t*fps);$("clock").textContent=t.toFixed(2)+" / "+duration.toFixed(2)+" s";
      if(arenaOnly)return;
      const choice=$("reference-kind").selectedIndex;
      const followup=choice===0 && original.followup && $("timing").value==="phase" && t>=original.followup.start;
      const ref=followup?original.followup:references[choice];
      let i=0,refTime=0;
      if(followup){
        i=t<2.8?1:ref.images.length-1;
        refTime=ref.frames.slice(0,i).reduce((duration,frame)=>duration+frame[1],0);
      }else if(choice===0 && $("timing").value==="phase"){
        const times=poseTimes[key];
        while(i+1<ref.images.length && t>=(times[i+1]??Infinity))i++;
        refTime=ref.frames.slice(0,i).reduce((duration,frame)=>duration+frame[1],0);
      }else{
        if($("timing").value==="phase" && ref.eventMap && scene.effectEvents){
          const anchors=(ref.timelineEventMap??ref.eventMap).map(([name,at])=>[scene.effectEvents[name],ref.timelineEventMap?at:at-ref.sourceStart]);
          refTime=anchors.at(-1)[1]+Math.max(0,t-anchors.at(-1)[0]);
          if(t<=anchors[0][0])refTime=anchors[0][1];
          else for(let a=1;a<anchors.length;a++){
            if(t<=anchors[a][0]){
              const [t0,r0]=anchors[a-1],[t1,r1]=anchors[a];
              refTime=r0+(r1-r0)*(t-t0)/(t1-t0);break;
            }
          }
          refTime=Math.min(ref.total,refTime);
        }else if($("timing").value==="phase" && ref.sourceRelease && scene.crossbowEvents){
          const {release,contact}=scene.crossbowEvents;
          const anchors=[[release-.16,0],[release,ref.sourceRelease-ref.sourceStart],
            [contact,ref.sourceContact-ref.sourceStart],[contact+.36,ref.total]];
          refTime=ref.total;
          if(t<=anchors[0][0])refTime=0;
          else for(let a=1;a<anchors.length;a++){
            if(t<=anchors[a][0]){
              const [t0,r0]=anchors[a-1],[t1,r1]=anchors[a];
              refTime=r0+(r1-r0)*(t-t0)/(t1-t0);break;
            }
          }
        }else refTime=$("timing").value==="native"?Math.min(t,ref.total)
          :ref.duration?ref.total*Math.max(0,Math.min(1,(t-ref.start)/ref.duration)):0;
        if(ref.loop)refTime=t%ref.total;
        let elapsed=refTime;
        while(i+1<ref.images.length && elapsed>=ref.frames[i][1]){elapsed-=ref.frames[i][1];i++;}
      }
      if(choice===0 && poseSource && $("timing").value==="phase" && t>=poseSpan[0] && t<=poseSpan[1])i=-2;
      $("refclock").textContent=(ref.sourceTimes?.[i]??refTime+(ref.sourceStart??0)).toFixed(2)+" s";
      const index=choice+"/"+(followup?"followup/":"")+i;
      if(refIndex!==index){
        $("ref").src=i===-2?poseSource.src:ref.images[i].src;
        $("evidence").textContent=i===-2
          ? (key==="120"?"原游戏 animeMan/sun/frame_00001.png。双手抬至头侧，作为闪光起手的姿势参考。":"原游戏 animeMan/wukong/frame_00003.png。单膝抬起，另一腿下伸，作为悬停姿势参考。")
          : ref.source+"。"+ref.note+(choice===0?" 此项核对动作，当前游戏的旧装甲造型单独保留作参考。":"");
        $("original").href=i===-2?poseSource.src:/^https?:/.test(ref.url)?ref.url:asset(ref.url);
        $("original").textContent=/\.(webm|mp4|gif)$/.test(ref.url)?"单独观看原参考":"查看原尺寸素材";
        $("detail").hidden=choice!==0 || !original.detail;
        refIndex=index;
      }
    }
    function playback(on){playing=on;last=performance.now();$("play").textContent=on?"暂停":"播放";}
    function seek(time){t=Math.max(0,Math.min(duration,time));playback(false);render();}
    $("seek").oninput=e=>seek(Number(e.target.value)/fps);
    $("prev").onclick=()=>seek((Math.round(t*fps)-1)/fps);
    $("next").onclick=()=>seek((Math.round(t*fps)+1)/fps);
    $("play").onclick=()=>{if(t>=duration)t=0;playback(!playing);render();};
    $("restart").onclick=()=>{t=0;playback(true);render();};
    $("speed").onchange=e=>{speed=Number(e.target.value);last=performance.now();};
    $("distance").oninput=e=>{scene.target=Number(e.target.value);render();};
    $("target-motion").onchange=e=>{scene.targetMotion=e.target.value;render();};
    function changeReference(){
      if(arenaOnly)return;
      if(key==="040"){
        const ref=references[$("reference-kind").selectedIndex];
        duration=$("timing").value==="native"&&ref.eventMap?Math.max(move.duration,ref.total):move.duration;
        $("seek").max=Math.ceil(duration*fps);
        if(t>duration)t=0;
      }
      render();
    }
    $("timing").onchange=changeReference;
    $("reference-kind").onchange=changeReference;
    $("mode").onchange=e=>{scene.mode=e.target.value;render();};
    $("actors-only").onchange=e=>{scene.actorsOnly=e.target.checked;render();};
    function tick(now){
      if(playing){t=Math.min(duration,t+Math.max(0,now-last)*speed/1000);render();if(t===duration){if($("loop").checked)t=0;else playback(false);}}
      last=now;requestAnimationFrame(tick);
    }
    render();canvas.dataset.ready="true";requestAnimationFrame(tick);
  } catch(error){
    $("clock").textContent="加载失败 · "+error.message;
    console.error(error);
  }
})();

