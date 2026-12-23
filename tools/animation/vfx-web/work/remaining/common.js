/* Shared skills. Body poses, stock particle cells and attachment pivots are from the duel project. */
(() => {
  const base = new URL(".", document.currentScript.src);
  const images = {};
  const timing = {slash:[24,3,136,104,44,70],hit:[16,2,136,80,44,44],dust:[25,4,176,80,88,60],ward:[34,5,148,104,40,64]};
  const poses = ["idle","guard","jump","sword-idle","sword-ready","sword-strike","sword-run-a","sword-run-b","seal","dodge","crossbow","crossbow-up","crossbow-empty","crossbow-up-empty"];
  const files = [...poses.map(n=>[n,"art/"+n]),
    ["body-run-a","art/run-a"],["body-run-b","art/run-b"],
    ...Object.keys(timing).map(n=>[n,"warrior-refs/fx-"+n]),
    ["shield","art/shield"],["bolt","warrior-refs/bolt"]];
  window.commonReady = Promise.all(files.map(([key,path])=>new Promise((resolve,reject)=>{
    const im=images[key]=new Image(); im.onload=resolve; im.onerror=()=>reject(new Error(path));
    im.src=new URL(path+".webp",base);
  })));
  const sat=n=>Math.min(1,Math.max(0,n));
  const ease=(t,a,b)=>{ const u=sat((t-a)/(b-a));return u*u*(3-2*u); };
  window.drawCommon=(s,id,t)=>{
    const {ctx:c,x,target,y,mode}=s, dir=Math.sign(target-x)||1;
    function art(key,px,py,w,face=dir,angle=0){
      const im=images[key]; if(!im.naturalWidth)return;
      const h=w*im.height/im.width;
      c.save();c.translate(px,py);c.rotate(angle);c.scale(face,1);c.drawImage(im,-w/2,-h/2,w,h);c.restore();
    }
    function fx(key,start,duration,px,py,width,face=dir){
      const u=(t-start)/duration,im=images[key]; if(u<0||u>=1||!im.naturalWidth)return;
      const [n,rows,w,h,ox,oy]=timing[key], i=Math.floor(n*u),sw=im.width/8,sh=im.height/rows;
      c.save();c.translate(px,py);c.scale(face*width/w,width/w);
      c.drawImage(im,(i%8)*sw,Math.floor(i/8)*sh,sw,sh,-ox,-oy,w,h);c.restore();
    }
    const strike=id==="000",jump=id==="001",guard=id==="002";
    const p=sat((t-.78)/1.06), airborne=4*p*(1-p);
    const dash=ease(t,.55,1.16)*(1-ease(t,1.62,2.18));
    const ax=strike?x+(target-x-dir*Math.min(62,Math.abs(target-x)*.7))*dash:x;
    const ay=y-(jump?112*airborne:0);
    const rivalY=y-(strike&&mode==="miss"?98*airborne:0);
    const recoil=strike&&mode==="hit"?16*Math.sin(Math.PI*sat((t-1.32)/.29)):0;
    const oppShoots=jump||guard;
    if(id==="003"&&window.chargeFX.volume){
      s.effectEvents=window.chargeFX.events;
      window.chargeFX.render(c,t,ax,ay,target,images[t>.55&&t<2.2?"seal":"idle"],images.idle);
      return;
    }
    if(oppShoots&&t>.70&&t<1.45)art((guard&&mode==="miss"?"crossbow-up":"crossbow")+(t>=.94?"-empty":""),target,y-(367/384-.5)*155,155,-dir);
    else s.fighter(target+dir*recoil,rivalY,"idle",{flip:dir>0});
    let pose=strike?"sword-idle":"idle";
    if(strike&&t>.45&&t<2.18)pose=t<.65?"sword-ready":dash<.97?(Math.floor(t*14)%2?"sword-run-a":"sword-run-b"):t<1.31?"sword-ready":"sword-strike";
    if(jump&&t>.64&&t<2)pose=airborne>.08?"jump":"dodge";
    if(guard&&t>.62&&t<2.31)pose="guard";
    if(id==="003"&&t>.55&&t<2.2)pose="seal";
    const actor=()=>art(pose,ax,ay-(367/384-.5)*155,155);
    if(id==="003"){
      s.effectEvents=window.chargeFX.events;
      window.chargeFX.draw(c,ax,ay,t,actor);
      return;
    }
    actor();
    if(strike){
      fx("slash",1.26,.39,ax+dir*24,y-44,105);
      if(mode==="hit")fx("hit",1.34,.38,target,y-54,91);
      if(mode==="block"){
        if(t>.7&&t<1.94)art("shield",target-dir*26,y-49,53,-dir);
        fx("ward",1.34,.43,target-dir*27,y-50,91,-dir);
      }
    }
    if(jump||guard){
      const shieldRX=55/2,shieldRY=55*156/128/2;
      const shieldFront=31+shieldRX*Math.sqrt(1-(20/shieldRY)**2);
      const contact=x+dir*shieldFront,sx=target-dir*57,sy=y-(guard&&mode==="miss"?80:71),ey=y-(guard&&mode==="miss"?195:71);
      const dx=contact-sx,dy=ey-sy,distance=Math.hypot(dx,dy),vx=1800*dx/distance,vy=1800*dy/distance;
      const inter=.94+distance/1800,stop=guard&&mode!=="miss"?inter:2.25;
      if(t>=.94&&t<stop){
        const px=sx+vx*(t-.94),py=sy+vy*(t-.94),angle=Math.atan2(vy,vx)-(dir>0?Math.PI:0);
        art("bolt",px-vx/1800*16,py-vy/1800*16,32,-dir,angle);
      }
      if(guard&&t>.55&&t<2.4)art("shield",x+dir*31,y-51,55);
      if(guard&&mode!=="miss")fx("hit",inter,.28,contact,ey,70);
      if(jump){fx("dust",.78,.3,x,y,90);fx("dust",1.84,.45,x,y,132);}
    }

  };
})();
