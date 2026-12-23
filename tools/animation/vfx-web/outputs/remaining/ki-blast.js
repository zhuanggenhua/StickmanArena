/* 113: Dragon Ball Ki Blast, a single-shot adaptation of DBFZ 5S. */
(()=>{
  const base=new URL('art/',document.currentScript.src),images={};let motion;
  const asset=path=>{const u=new URL(path,base);u.searchParams.set('v',window.remainingRevision);return u;};
  window.kiBlastReady=new URLSearchParams(location.search).get('id')!=='113'?Promise.resolve():(async()=>{
    await window.kiImpactReady;
    await window.kiLayerReady;
    motion=await fetch(asset(window.remainingMoves['113'].motion||'ki-blast/motion.json')).then(r=>r.json());
    await Promise.all(['shield','jump',...motion.frames.map((_,i)=>'cast-'+String(i).padStart(2,'0')),...Array.from({length:13},(_,i)=>'hurt-'+String(i).padStart(2,'0'))].map(async name=>{
      const root=name.startsWith('cast-')?(motion.imageRoot||'ki-blast/'):'ki-blast/';
      const im=images[name]=new Image();im.src=asset(name==='shield'?'shield.webp':name==='jump'?'sokidan/jump.webp':root+name+'.webp');await im.decode();
    }));
  })();
  const TAU=Math.PI*2,clamp=u=>Math.max(0,Math.min(1,u)),ease=u=>{u=clamp(u);return u*u*(3-2*u);};
  window.drawKiBlast=(s,t)=>{
    const c=s.ctx,dir=s.target>=s.x?1:-1,release=motion.release,speed=2100;
    const muzzle={x:s.x+dir*motion.muzzle[0],y:s.y+motion.muzzle[1]};
    let i=0;
    if(motion.frames[0].at!==undefined){while(i+1<motion.frames.length&&t>=motion.frames[i+1].at)i++;}
    else i=Math.min(motion.frames.length-1,Math.floor(t*30));
    const targetY=at=>s.mode==='miss'?s.y-105*Math.sin(Math.PI*clamp((at-(release+Math.max(0,(s.target-muzzle.x)*dir)/speed-.40))/.80)):s.y;
    const wall=s.target-dir*(s.mode==='block'?36:17),travel=(wall-muzzle.x)*dir;
    const contactTime=release+Math.max(0,travel-(window.kiLayerFX?.enabled?28:17))/speed;
    const contact=s.mode==='miss'?Infinity:contactTime,age=t-contact;
    const reach=muzzle.x+dir*speed*Math.max(0,t-release);
    s.effectEvents={prepare:0,gather:motion.events?.gather??4/30,coil:motion.events?.coil??7/30,weightShift:motion.events?.weightShift??9/30,release,contact,referenceFlight:release+(contactTime-release)*.55,impactPeak:contact+.067,impactEnd:contact+.48,recovery:motion.recovery};
    s.kiBlastState={release,contact,contactX:wall,contactY:muzzle.y,projectileX:reach,contactCount:Number(t>=contact),hitCount:Number(s.mode==='hit'&&t>=contact)};
    function body(name,x,y,face=dir,flash=false){
      if(name==='idle'){s.fighter(x,y,'idle',{flip:face<0});return;}
      c.save();c.translate(x,y);c.scale(face,1);
      if(flash){
        c.filter='brightness(0) saturate(100%) invert(92%) sepia(80%) saturate(500%)';
        c.globalAlpha*=.32*(1-clamp(age/.045));
      }
      c.drawImage(images[name],-75.6,-150.78,151.2,151.2);c.restore();
    }
    const recoil=s.mode==='hit'&&age>=0?dir*14*(1-Math.exp(-age/.025))*Math.exp(-age/.24):0;
    let victim='idle';
    if(s.mode==='miss'&&targetY(t)<s.y-.5)victim='jump';
    if(s.mode==='hit'&&age>=0&&age<.34){
      const reaction=age<.06?age/.06*.5:.5+(age-.06)/.28*.5;
      victim='hurt-'+String(Math.min(12,Math.floor(reaction*12))).padStart(2,'0');
    }
    if(!s.actorsOnly)window.kiBlastFX.impactBack?.(c,{x:wall,y:muzzle.y,ground:s.y,dir,age,blocked:s.mode==='block'});
    body(victim,s.target+recoil,targetY(t),-dir);
    if(!s.actorsOnly&&s.mode==='hit'&&age>=0&&age<.045)body(victim,s.target+recoil,targetY(t),-dir,true);
    if(s.mode==='block'){
      const im=images.shield,w=54,h=w*im.height/im.width;
      c.drawImage(im,s.target-dir*35-w/2,s.y-54-h/2,w,h);
    }
    const caster=!motion.holdLast&&(t===0||t>=motion.recovery)?'idle':'cast-'+String(i).padStart(2,'0');
    if(s.actorsOnly){body(caster,s.x,s.y);return;}
    // The actor track above is unchanged. VFX receive positions and events only.
    const fx=window.kiBlastFX;
    const charging=t>.065&&t<release&&motion.frames[i].gatherVisible!==false;
    const occluded=motion.frames[i].gatherOccluded;
    function charge(){
      const wrist=motion.frames[i].wrist;
      fx.charge(c,{x:s.x+dir*((wrist[0]-360)*.21),y:s.y+(wrist[1]-718)*.21,t,amount:ease((t-.065)/.11)});
    }
    if(charging&&occluded)charge();
    body(caster,s.x,s.y);
    if(charging&&!occluded)charge();
    if(t>=release&&t<contact&&reach>-110&&reach<1080)
      fx.projectile(c,{x:reach,y:muzzle.y,dir,age:t-release,distance:speed*(t-release)});
    fx.muzzle(c,{x:muzzle.x,y:muzzle.y,dir,age:t-release});
    fx.impact(c,{x:wall,y:muzzle.y,ground:s.y,dir,age,blocked:s.mode==='block'});
  };
})();
