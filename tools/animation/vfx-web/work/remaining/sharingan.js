/* 121: normal Sharingan eye state and a copy-of-113 demonstration.
 * Eye close-up -> overexposure -> rotating emissive iris -> red exposure.
 * Copied jutsu call the SAME kiBlastFX renderer as the opponent and move 113.
 */
(() => {
  if(new URLSearchParams(location.search).get('id')!=='121')return;
  const root=new URL('art/',document.currentScript.src),images={};
  const hidden=new Set(),clamp=x=>Math.max(0,Math.min(1,x));
  const smooth=x=>{x=clamp(x);return x*x*(3-2*x);};
  const identity={asset:'art/ki-impact-flipbook/projectile-flow.png',renderer:'kiBlastFX',name:'气波'};
  const entryDuration=.4;
  const eyeSurface=document.createElement('canvas');eyeSurface.width=960;eyeSurface.height=400;
  const eyeContext=eyeSurface.getContext('2d');
  let optical;
  window.sharinganReady=(async()=>{
    await Promise.all([window.kiImpactReady,window.kiLayerReady]);
    for(const [name,path] of [['eye','sharingan/cinematic-v2/frame-005.png'],['iris','sharingan/iris.png'],['shield','shield.webp']]){
      const im=images[name]=new Image(),url=new URL(path,root);url.searchParams.set('v',window.remainingRevision);im.src=url;await im.decode();
    }
    optical=window.makeSharinganMaterial(images.iris);
  })();
  function eyeView(){
    // User presentation: one fixed eye close-up, no medium/near recut.
    return {scale:1.50,x:480,y:200};
  }
  function closeup(ctx,age,opacity){
    const c=eyeContext,im=images.eye;
    c.clearRect(0,0,960,400);
    const echo=hidden.has('echo')?0:smooth((age-.19)/.045)*(1-smooth((age-.31)/.13));
    c.save();c.globalCompositeOperation='lighter';
    // Short, very slight optical contour echoes over one fixed close-up.
    // They share one pupil anchor and do not introduce another camera shot.
    for(const [spread,weight]of [[.012,.06*echo],[.006,.12*echo],[0,1-.18*echo]]){
      if(!weight)continue;
      const view=eyeView();
      view.scale*=1+spread;
      c.globalAlpha=weight;
      c.drawImage(im,view.x-342.04*view.scale,view.y-134.29*view.scale,im.width*view.scale,im.height*view.scale);
    }
    c.restore();
    if(!hidden.has('grade')){
      // Soft spatial opacity reveal of the actual eye texture, never a white
      // exposure pulse. The mask converges to uniform opacity at the fade end.
      const remainder=1-smooth(age/.28);
      const reveal=c.createLinearGradient(140,60,820,330);
      reveal.addColorStop(0,'rgba(255,255,255,1)');
      reveal.addColorStop(.5,`rgba(255,255,255,${1-.18*remainder})`);
      reveal.addColorStop(1,`rgba(255,255,255,${1-.40*remainder})`);
      c.save();c.globalCompositeOperation='destination-in';c.fillStyle=reveal;c.fillRect(0,0,960,400);c.restore();
    }
    // Existing image supplies lid shading; the added gradient changes opacity,
    // without recoloring the sclera or creating an entrance exposure pulse.
    ctx.save();ctx.globalAlpha=opacity;ctx.drawImage(eyeSurface,0,0);ctx.restore();
  }
  // Static anatomy, animated multi-exposure/camera/light treatment. The iris
  // material and all subsequent effects retain their previous local timing.
  function activationInsert(ctx,age){
    if(age<0||age>=1.24+entryDuration)return;
    if(['closeup','iris','glow','flash'].every(id=>hidden.has(id)))return;
    const a=age-entryDuration;
    const enter=smooth(age/.28),exit=1-smooth((a-.96)/.22);
    const strength=enter*exit,isolate=smooth((a-.30)/.14);
    ctx.save();ctx.fillStyle=`rgba(0,${Math.round(isolate*28)},${Math.round(isolate*5)},${strength})`;ctx.fillRect(0,0,960,400);
    if(!hidden.has('closeup')&&a<.38)closeup(ctx,age,enter*(1-smooth((a-.23)/.10)));
    ctx.restore();
    const symbol=smooth((a-.37)/.14)*exit;
    if(symbol>0&&(!hidden.has('iris')||!hidden.has('glow'))){
      const u=clamp((a-.43)/.65),rx=97+111*u+12*u*u;
      optical.draw(ctx,{x:480,y:200,rx,ry:rx*.72,angle:Math.PI/3-(a-.43)*24,
        opacity:symbol,blurAngle:.13*smooth((a-.43)/.12),body:!hidden.has('iris'),glow:!hidden.has('glow')});
    }
    if(!hidden.has('flash')){
      const white=smooth((a-.20)/.10)*(1-smooth((a-.33)/.19));
      const red=smooth((a-.97)/.065)*(1-smooth((a-1.11)/.13));
      ctx.save();
      if(white>0){ctx.fillStyle=`rgba(235,255,243,${white*.96})`;ctx.fillRect(0,0,960,400);}
      if(red>0){ctx.fillStyle=`rgba(226,0,0,${red})`;ctx.fillRect(0,0,960,400);}
      ctx.restore();
    }
  }
  window.sharinganFX={hidden,identity,renderer:'单次眼部特写柔和淡入＋轻叠影＋GPU旋转瞳纹辉光 · 同款气波复制示例'};
  window.drawSharingan=(s,t)=>{
    const c=s.ctx,dir=s.target>=s.x?1:-1,y=s.y,hand=y-60;
    const activated=.25,insertAt=.25,observed=1.65+entryDuration,recorded=observed+.025,replay=2.45+entryDuration,close=3.7+entryDuration;
    const projectileSpeed=2100;
    const sourceMuzzle=s.target-dir*58,sourceContact=s.x+dir*18;
    const incomingAt=observed+Math.max(0,(sourceMuzzle-sourceContact)*dir-28)/projectileSpeed;
    const replayMuzzle=s.x+dir*58,wall=s.target-dir*(s.mode==='block'?36:18);
    const expectedContact=replay+Math.max(0,(wall-replayMuzzle)*dir-28)/projectileSpeed;
    const contact=s.mode==='miss'?Infinity:expectedContact;
    const incomingAge=t-incomingAt,replayAge=t-contact;
    const incoming={x:sourceContact,y:hand,ground:y,dir:-dir,age:incomingAge,blocked:false};
    const copied={x:wall,y:hand,ground:y,dir,age:replayAge,blocked:s.mode==='block'};
    const fx=window.kiBlastFX;
    const later=insertAt+entryDuration;
    s.effectEvents={begin:0,prepare:.20,awake:activated,fade:insertAt+.15,echo:insertAt+.23,eyeHold:insertAt+.43,white:later+.30,iris:later+.43,spin:later+.53,push:later+.81,peak:later+.96,flash:later+1.035,state:later+1.24,observe:observed,record:recorded,replay,contact:expectedContact,clear:close};
    s.sharinganState={active:t>=activated&&t<close,recorded:t>=recorded,copiedName:identity.name,
      sourceIdentity:identity.asset,replayIdentity:identity.asset,sharedRenderer:identity.renderer,
      sourceSpeed:projectileSpeed,replaySpeed:projectileSpeed,
      incomingAt,contact:expectedContact,
      status:t<activated?'未开启':t<recorded?'写轮眼 · 观察':t<replay?'已复制：气波':t<close?'复现：气波':'复制演示结束'};
    if(!hidden.has('source'))fx.impactBack(c,incoming);
    if(!hidden.has('replay'))fx.impactBack(c,copied);
    const poseTime=t-entryDuration;
    let casterPose=poseTime>1.45&&poseTime<2.85?(poseTime>2.35?'attack':'charge'):'idle';
    if(incomingAge>=0&&incomingAge<.20)casterPose='hurt';
    let targetPose=poseTime>1.45&&poseTime<1.95?'attack':'idle',targetY=y;
    if(s.mode==='hit'&&replayAge>=0&&replayAge<.28)targetPose='hurt';
    if(s.mode==='miss'){
      const u=clamp((t-(expectedContact-.23))/.64);
      targetY-=Math.sin(u*Math.PI)*105;
      if(targetY<y-.5)targetPose='jump';
    }
    s.fighter(s.target,targetY,targetPose,{flip:dir>0});
    s.fighter(s.x,y,casterPose,{flip:dir<0});
    if(s.mode==='block'){
      const im=images.shield,w=54,h=w*im.height/im.width;
      c.drawImage(im,s.target-dir*35-w/2,y-54-h/2,w,h);
    }
    function projectile(start,origin,speed,direction,impact,layer){
      if(hidden.has(layer))return;
      if(t>=start&&t<impact){
        const distance=speed*(t-start),px=origin+direction*distance;
        if(px>-160&&px<1120)fx.projectile(c,{x:px,y:hand,dir:direction,age:t-start,distance});
      }
      fx.muzzle(c,{x:origin,y:hand,dir:direction,age:t-start});
    }
    projectile(observed,sourceMuzzle,projectileSpeed,-dir,incomingAt,'source');
    projectile(replay,replayMuzzle,projectileSpeed,dir,contact,'replay');
    if(!hidden.has('source'))fx.impact(c,incoming);
    if(!hidden.has('replay'))fx.impact(c,copied);
    activationInsert(c,t-insertAt);
  };
})();
