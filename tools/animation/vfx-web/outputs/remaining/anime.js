(() => {
  "use strict";
  const base = new URL("anime-refs/",document.currentScript.src);
  const strips = {};
  for (const id of ["110","112","141"]) {
    const img = new Image();
    img.src = new URL(id+"-strip.png",base);
    strips[id]=img;
  }
  for(const name of ["solar-pose","flight-pose"]){
    const img=new Image();img.src=new URL(name+".png",base);strips[name]=img;
  }
  for(const name of ["hit","smoke","parry"]){
    const img=new Image();img.src=new URL("../warrior-refs/fx-"+name+".webp",base);strips["fx-"+name]=img;
  }
  for(const name of ["sub-log","shield","ki-gold-strip",...Array.from({length:6},(_,i)=>"ki-impact-0"+i)]){
    const img=new Image();img.src=new URL("../art/"+name+".webp",base);strips[name]=img;
  }
  window.animeReady = Promise.all([window.sokidanReady,window.kiBlastReady,window.sharinganReady,...Object.entries(strips).map(async ([id,img]) => {
    try { await img.decode(); }
    catch { throw new Error("动漫特效图集载入失败 "+id+" · "+img.src); }
  })]);
  const clamp = v=>Math.min(1,Math.max(0,v));
  const phase=(t,a,b)=>clamp((t-a)/(b-a));
  const ease=v=>v*v*(3-2*v);
  const pulse=(v)=>Math.sin(Math.PI*clamp(v));
  const lerp=(a,b,q)=>a+(b-a)*q;
  window.drawAnime=function(s,id,t) {
    const {ctx:c,x,target,y,mode}=s;
    const dir=target>=x?1:-1, hand=y-68;
    const actor=(px=x,py=y,pose="idle",opts={})=>s.fighter(px,py,pose,{flip:dir<0,...opts});
    const enemy=(px=target,py=y,pose="idle",opts={})=>s.fighter(px,py,pose,{flip:dir>0,...opts});
    function strip(k,f,px,bottom,w,h=w){
      const img=strips[k];
      if(img.complete && img.naturalWidth) c.drawImage(img,Math.floor(f)*192,0,192,192,px-w/2,bottom-h,w,h);
    }
    function specialPose(name,px,py){
      c.save();c.translate(px,py);c.scale(dir,1);
      c.drawImage(strips[name],-75.6,-150.78,151.2,151.2);c.restore();
    }
    function line(points,color,width) {
      c.beginPath(); c.moveTo(...points[0]); for(const p of points.slice(1)) c.lineTo(...p);
      c.strokeStyle=color;c.lineWidth=width;c.lineJoin="round";c.lineCap="round";c.stroke();
    }
    function sourceEffect(name,px,py,q,width){
      if(q<=0||q>=1)return;
      const img=strips["fx-"+name],counts={hit:[16,2],smoke:[39,5],parry:[31,4]};
      const [count,rows]=counts[name],frame=Math.min(count-1,Math.floor(q*count));
      const sw=img.width/8,sh=img.height/rows,height=width*sh/sw;
      c.drawImage(img,frame%8*sw,Math.floor(frame/8)*sh,sw,sh,px-width/2,py-height/2,width,height);
    }
    function burst(px,py,q,scale=1){sourceEffect("hit",px,py,q,90*scale);}
    function smoke(px,py,q,width=155) {
      sourceEffect("smoke",px,py,q,width);
    }
    function orb(px,py,q,r=32) {strip("112",Math.min(20,Math.floor(q*20)),px,py+r/2,r);}
    function impact(px,py,start){
      const q=phase(t,start,start+.45);
      sourceEffect(mode==="block"?"parry":"hit",px,py,q,122);
    }
    c.save();
    if(id==="110"){
      const release=.52,muzzle=target-dir*42,contactX=x+dir*18;
      const contact=release+Math.abs(muzzle-contactX)/900;
      const vanish=contact-.04,reappear=vanish+.267,settle=reappear+.40;
      const age=t-vanish;
      const front=window.substitutionSmoke(c,x,y-60,age+.035);
      const destination=Math.max(72,Math.min(888,target+dir*100));
      s.effectEvents={prepare:release,vanish,reappear,settle,contact,smokeEnd:vanish+5/12};
      enemy(target,y,t>=release-.1&&t<settle+.18?"attack":"idle",{
        flip:t<settle+.18?dir>0:destination<target
      });
      if(t<vanish)actor(x,y,t>release?"charge":"idle",{alpha:1-ease(phase(t,vanish-.035,vanish))});
      if(t>=reappear)actor(destination,y,"idle",{flip:destination>target,alpha:lerp(.28,1,phase(t,reappear,settle))});
      // The replacement stays at the attacked location. Only its whole rigid
      // image rotates and falls; the character never slides across the field.
      if(t>=vanish){
        const im=strips["sub-log"],w=110,h=w*im.height/im.width;
        const angle=-dir*(1-ease(phase(age,.165,.535)));
        const extent=Math.abs(Math.sin(angle))*w/2+Math.abs(Math.cos(angle))*h/2;
        const cy=Math.min(y+1-extent,y-73+96*phase(age,.14,.60)**2);
        c.save();c.translate(x+dir*8*ease(phase(age,.14,.42)),cy);c.rotate(angle);
        c.drawImage(im,-w/2,-h/2,w,h);c.restore();
      }
      if(t>=release&&t<contact){
        const px=muzzle-dir*900*(t-release);
        orb(px,hand,.6,30);
      }
      front();
      if(t>=contact)burst(contactX,hand,phase(t,contact,contact+.22),1.25);

    }else if(id==="112"){
      window.drawSokidan(s,t);
    }else if(id==="113"){
      window.drawKiBlast(s,t);
    }else if(id==="120"){
      const dash=ease(phase(t,1.32,1.54))*(1-ease(phase(t,1.98,2.63)));
      const struck=mode==="hit"&&t>=1.54&&t<1.82;
      enemy(target+(mode==="hit"?dir*13*pulse(phase(t,1.54,2.1)):0),y-(mode==="miss"?80*pulse(phase(t,1.24,2)):0),struck?"hurt":t<1.32?"attack":"idle");
      if(t>.32&&t<1.3)specialPose("solar-pose",x,y);else actor(lerp(x,target-dir*85,dash),y,dash>.3?"attack":"idle");
      s.effectEvents=window.solarFlareFX.events;
      window.solarFlareFX.draw(c,{x,y,t,dir});
    }else if(id==="121"){
      window.drawSharingan(s,t);
    }else if(id==="122"){
      enemy();
      const pose=t>.24?"charge":"idle";
      const airborne=t>=window.flightFX.eventsRise;
      window.flightFX.draw(s,t,airborne?strips["flight-pose"]:s.actors[pose],
        foot=>airborne?specialPose("flight-pose",x,foot):actor(x,y,pose),
        (px,py,distance)=>orb(px,py-4,(Math.floor(distance/22)%16+2)/20,32));
    }else if(id==="133"){
      const q=ease(phase(t,.6,1.06)),pose=t>1.38&&t<1.91?"attack":"idle";
      enemy(target,y,t>2.05&&t<2.8?"attack":"idle");
      for(const off of [-71,76]){
        const lost=off>0&&mode!=="miss"&&t>=2.7;
        if(q>0&&!lost)actor(x+dir*off*q,y,pose);
        smoke(x+dir*off,y-48,phase(t,.58,1.26));
        if(lost)smoke(x+dir*off,y-46,phase(t,2.69,3.32));
      }
      actor(x,y,t>.24&&t<.75?"charge":pose);
      if(t>2.12&&t<(mode==="miss"?2.97:2.7))orb(lerp(target-dir*35,x+dir*76,((t-2.12)/.58)),hand-(mode==="miss"?85:0),.55);
    }else if(id==="141"){
      enemy();const q=phase(t,.5,1.83);
      if(q>0&&q<1)strip("141",Math.min(8,Math.floor(q*9)),x,y+4,182,185);
      actor(x,y,t>.36&&t<1.71?"charge":"idle",{gold:t>=1.19});
      burst(x,y-64,phase(t,1.14,1.63),2);
    }
    c.restore();
  };
})();
