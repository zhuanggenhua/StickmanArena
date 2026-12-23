/* Complete stick-figure cels, original props and source effect sequences. */
(() => {
  const root = new URL("warrior-refs/", document.currentScript.src);
  const images = {};
  const stock = {hit:[16,8,2], slash:[24,8,3], ward:[34,8,5], dust:[25,8,4], aura:[42,8,6], charge:[25,8,4], parry:[31,8,4], arc:[31,8,4], smoke:[39,8,5]};
  const bodies = "idle guard ward potion-ready potion-lift potion-sip potion-sip-low potion-ready-empty potion-lift-empty potion-stow dig dig-recover crossbow-load crossbow crossbow-empty crossbow-down crossbow-down-empty windup shield-impact run-a run-b seal strike sword-ready sword-strike awakened-idle awakened-ward awakened-strike".split(" ");
  const names = [...bodies.map(p=>"body-"+p), ...Object.keys(stock).map(p=>"fx-"+p), "shield","bolt","floor-pit","floor-trap","palisade","blade"];
  window.warriorReady = Promise.all(names.map(name => new Promise((resolve,reject)=>{
    const im = new Image(); images[name]=im; im.onload=resolve; im.onerror=()=>reject(new Error(name));
    const file=name==="shield"?"../art/shield.webp":name.startsWith("body-")?"../art/"+name.slice(5)+".webp":name+".webp";
    im.src=new URL(file,root);
  })));
  const clamp=n=>Math.min(1,Math.max(0,n));
  function ramp(t,a,b) {const u=clamp((t-a)/(b-a)); return u*u*(3-2*u);}
  function crossbowState(s,id,t) {
    const wall=id==="041",start=wall?1.88:1.20,speed=wall?1900:1800;
    const x=s.x+(334-192)*155/384;
    const y=s.y-(wall?56:0)-(367-(wall?209.8:191))*155/384;
    const contactX=s.target-(s.mode==="block"?59:15);
    const contactY=wall?s.y-71:y;
    const dx=contactX-x,dy=contactY-y,distance=Math.hypot(dx,dy);
    const vx=speed*dx/distance,vy=speed*dy/distance,contact=start+distance/speed;
    const age=t-contact,hit=s.mode==="hit"&&age>=0;
    return {start,contact,age,x,y,vx,vy,angle:Math.atan2(vy,vx),contactX,contactY,
      targetRecoil:hit?12*(1-Math.exp(-age/.022))*Math.exp(-age/.13):0,
      shooterRecoil:t>=start?-3*Math.sin(Math.PI*clamp((t-start)/.12)):0,
      targetFlash:hit?.22*clamp(1-age/.065):0,
      targetPose:hit&&age<.19?"hurt":s.mode==="block"?"charge":"idle"};
  }
  window.drawWarrior = function(s,id,t) {
    const {ctx:c,x,target,y,mode}=s;
    const miss=mode==="miss", block=mode==="block", hit=!miss&&!block;
    const shot=["012","041"].includes(id)?crossbowState(s,id,t):null;
    if(shot)s.crossbowEvents={release:shot.start,contact:shot.contact};
    function art(key,cx,cy,w,mirror=false,angle=0) {
      const im=images[key]; if (!im?.naturalWidth) return;
      const h=w*im.height/im.width;
      c.save(); c.translate(cx,cy); c.rotate(angle); if(mirror)c.scale(-1,1);
      c.drawImage(im,-w/2,-h/2,w,h); c.restore();
    }
    function burst(key,start,duration,cx,cy,w) {
      const u=(t-start)/duration, im=images["fx-"+key];
      if(u<0||u>=1||!im.naturalWidth)return;
      const [n,cols,rows]=stock[key],i=Math.floor(n*u),sw=im.width/cols,sh=im.height/rows,h=w*sh/sw;
      const origin={dust:[88/176,60/80],hit:[44/136,44/80],ward:[40/148,64/104],parry:[100/200,64/112]}[key]??[.5,.5];
      c.drawImage(im,(i%cols)*sw,Math.floor(i/cols)*sh,sw,sh,cx-w*origin[0],cy-h*origin[1],w,h);
    }
    function line(points,color,width) {
      c.beginPath(); c.moveTo(...points[0]); for(const p of points.slice(1))c.lineTo(...p);
      c.strokeStyle=color;c.lineWidth=width;c.lineJoin="round";c.stroke();
    }
    function bolt(px,py,angle,alpha=1,trail=false) {
      c.save();c.translate(px,py);c.rotate(angle);c.globalAlpha*=alpha;
      if(trail){
        const gradient=c.createLinearGradient(-62,0,-16,0);
        gradient.addColorStop(0,"#efae3500");gradient.addColorStop(.8,"#e8ae4355");gradient.addColorStop(1,"#ffd97b99");
        c.fillStyle=gradient;c.beginPath();c.moveTo(-62,0);c.quadraticCurveTo(-32,-2,-16,-.9);
        c.lineTo(-16,.9);c.quadraticCurveTo(-32,2,-62,0);c.fill();
      }
      line([[-28,0],[-5,0]],"#17232d",4);
      line([[-28,-.9],[-5,-.9]],"#caaa6e",1.2);
      c.beginPath();c.moveTo(1,0);c.lineTo(-8,-3.3);c.lineTo(-6,0);c.lineTo(-8,3.3);c.closePath();c.fillStyle="#f9f6dc";c.fill();
      c.beginPath();c.moveTo(-27,0);c.lineTo(-33,-3.4);c.lineTo(-28,-3.4);c.lineTo(-22,0);c.lineTo(-28,3.4);c.lineTo(-33,3.4);c.closePath();c.fillStyle="#8dabb5";c.fill();
      if(trail){c.shadowColor="#ffe2a0";c.shadowBlur=4;line([[-6,-.1],[0,0]],"#fffde0",1.4);}
      c.restore();
    }
    function contactSpark(key,age,px,py,width,duration) {
      const q=age/duration;if(q<0||q>=1)return;
      const im=images["fx-"+key],[count,cols,rows]=stock[key],frame=Math.floor(q*count);
      const sw=im.width/cols,sh=im.height/rows,height=width*sh/sw;
      // The hit's visible white core is (44,44), independently of the original actor pivot.
      const pivot=key==="hit"?[44/136,44/80]:[100/200,64/112];
      if(key==="hit"&&age<.075){
        c.save();c.globalAlpha=clamp(1-age/.075);c.translate(px,py);
        const glow=c.createRadialGradient(0,0,1,0,0,20);
        glow.addColorStop(0,"#fff4caaa");glow.addColorStop(.25,"#ffc96055");glow.addColorStop(1,"#ffa94600");
        c.fillStyle=glow;c.fillRect(-20,-20,40,40);
        c.fillStyle="#fffce4";c.beginPath();c.moveTo(-14,-7);c.quadraticCurveTo(-3,-4,5,-1);
        c.lineTo(13,6);c.quadraticCurveTo(2,3,-5,1);c.closePath();c.fill();c.restore();
      }
      c.drawImage(im,frame%cols*sw,Math.floor(frame/cols)*sh,sw,sh,px-pivot[0]*width,py-pivot[1]*height,width,height);
    }
    function heart(cx,cy,size) {
      c.save(); c.translate(cx,cy); c.scale(size,size); c.fillStyle="#ff6b90";c.strokeStyle="#fff0ce";c.lineWidth=.13;
      c.beginPath();c.moveTo(0,1);c.bezierCurveTo(-2,-.4,-.8,-1.6,0,-.7);c.bezierCurveTo(.8,-1.6,2,-.4,0,1);c.fill();c.stroke();c.restore();
    }
    const melee=["021","022","023"].includes(id);
    const counter=["020","032"].includes(id);
    const trapX=x+84;
    const dash=ramp(t,1,1.54)*(1-ramp(t,2.05,2.65));
    let ax=x+(melee?(target-x-(id==="023"?68:55))*dash:0);
    const stopX=id==="020"?x+126:trapX+72;
    let tx=target-(counter?(target-stopX)*dash:0);
    const sun=id==="040"&&window.sunFX?window.sunFX.state(s):null;
    const evade=miss?(sun?Math.sin(Math.PI*clamp((t-1.26)/1.03))*129:shot?Math.sin(Math.PI*clamp((t-shot.contact+.24)/.55))*120:Math.sin(Math.PI*clamp((t-1.12)/.95))*72):0;
    const contact=sun?sun.contact:1.54;
    const recoil=hit?18*Math.sin(Math.PI*clamp((t-contact)/.46)):0;
    if(melee||id==="040")tx+=recoil;
    if(shot){tx+=shot.targetRecoil;ax+=shot.shooterRecoil;}
    const counterHit=counter&&!miss&&t>=contact&&t<contact+.26;
    if(counterHit)tx+=9*Math.sin(Math.PI*clamp((t-contact)/.26));
    const held=t>.42, active=t>.30&&t<2.48;
    let pose="idle", ay=y;
    if(melee&&active)pose=t<1?"windup":dash<.93?(Math.floor(t*12)%2?"run-a":"run-b"):id==="022"?"strike":"shield-impact";
    if(["010","013","020","030"].includes(id)&&held)pose="guard";
    if(id==="010"&&t>=.60&&t<2.06){
      pose=t<.80?"potion-ready":t<.96?"potion-lift":t<1.24?"potion-sip":t<1.52?"potion-sip-low":t<1.68?"potion-lift-empty":t<1.88?"potion-ready-empty":"potion-stow";
    }
    if(id==="011"&&active){pose=t<1.7?"dig":"dig-recover";ay+=100*ramp(t,.6,1.1)*(1-ramp(t,1.8,2.48));}
    if(id==="012"&&active)pose=t<1.05?"crossbow-load":t<shot.start?"crossbow":"crossbow-empty";
    if(id==="032"&&active)pose=t<.8?"seal":"dig-recover";
    if(id==="040"&&active)pose=t<1.32?"sword-ready":"sword-strike";
    if(id==="041"&&held){pose=t<1.15?"dig":t<2.8?(t<shot.start?"crossbow-down":"crossbow-down-empty"):"idle";ay-=56*ramp(t,.67,1.2);}
    if(id==="042"&&held)pose=t<1.05?"seal":t<1.50?"awakened-ward":t>1.9&&t<2.4?"awakened-strike":"awakened-idle";
    if(id==="011"&&held&&t<2.65)art("floor-pit",x,y,105*ramp(t,.42,.87)*(1-ramp(t,2.23,2.65)));
    if(id==="032"&&held&&(miss||t<2.65)){
      const tilt=miss?0:.55*ramp(t,contact,contact+.09)*(1-ramp(t,contact+.42,contact+.8));
      c.save();c.globalAlpha=1-ramp(t,2.2,2.65);c.translate(trapX-56,y);c.rotate(-tilt);
      art("floor-trap",56,-5,112*ramp(t,.45,.77));c.restore();
    }
    if(shot&&hit&&shot.age>=0&&shot.age<.42){
      bolt(shot.contactX+9+shot.targetRecoil,shot.contactY,shot.angle,clamp(1-shot.age/.42));
    }
    const incoming=["010","013","030"].includes(id);
    const shieldWidth=id==="030"?76:56;
    const shieldHeight=shieldWidth*156/128;
    const wallY=y-shieldHeight/2;
    const shieldCX=id==="030"?x+138:id==="010"?x+40:x+34;
    const shieldCY=id==="030"?wallY:y-53,level=y-71;
    const shieldEdge=shieldCX+shieldWidth/2*Math.sqrt(Math.max(0,1-((level-shieldCY)/(shieldHeight/2))**2));
    const intercept=.94+(target-57-shieldEdge)/1800;
    const reflected=intercept+(target-15-shieldEdge)/1800;
    if(incoming)s.crossbowEvents={release:.94,contact:intercept};
    const reflectedHit=id==="013"&&!miss&&t>=reflected&&t<reflected+.22;
    const opponentPose=sun&&hit&&t>=contact&&t<contact+.25?"hurt":shot?(miss&&evade>10?"jump":shot.targetPose):counterHit||reflectedHit?"hurt":counter&&dash>.8?"attack":block?"charge":"idle";
    if(incoming&&t>.70&&t<1.35&&!reflectedHit){
      c.save();c.translate(tx,y);c.scale(-1,1);art(t<.94?"body-crossbow":"body-crossbow-empty",0,-(367/384-.5)*155,155);c.restore();
    }else s.fighter(tx,y-evade,opponentPose,{flip:true,flash:shot?.targetFlash??0});
    if(id==="010"&&t>=1.16&&t<2.02){
      const q=(t-1.16)/.86;
      c.save();c.globalAlpha=Math.sin(Math.PI*q)*.24;
      const warm=c.createRadialGradient(ax,y-45,4,ax,y-45,64);
      warm.addColorStop(0,"#ffdf86");warm.addColorStop(1,"#ffbe4800");
      c.fillStyle=warm;c.fillRect(ax-64,y-109,128,128);c.restore();
    }
    c.save(); if(id==="011"){c.beginPath();c.rect(0,0,960,y+1);c.clip();}
    art("body-"+pose,ax,ay-(367/384-.5)*155,155); c.restore();
    function shield(cx,cy,w,spikes=false) {
      art("shield",cx,cy,w);
      if(spikes)for(let k=-1;k<=1;k++){
        const sy=cy+k*w*.23,xx=cx+w*(.4-.08*Math.abs(k));
        c.beginPath();c.moveTo(xx-7,sy-5);c.lineTo(xx+18,sy-3);c.lineTo(xx-8,sy+5);c.closePath();c.fillStyle="#c1e5e8";c.fill();c.strokeStyle="#39495a";c.lineWidth=1.8;c.stroke();
      }
    }
    const chest=y-53;
    if(id==="030"&&held){
      c.save();c.beginPath();c.rect(0,0,960,y+1);c.clip();
      for(let i=0;i<3;i++){
        const rise=ramp(t,.4+i*.16,.7+i*.16),cx=x+34+i*52;
        shield(cx,wallY+shieldHeight*(1-rise),76);
        burst("dust",.5+i*.16,.30,cx,y-3,82);
      }
      c.restore();
    }
    if(["010","013","020","023"].includes(id)&&held){
      const holdX=ax+(id==="010"?40:34);
      shield(holdX,chest,56*ramp(t,.42,.7),id==="020");
      burst("ward",.39,.53,holdX,chest,100);
    }
    if(id==="010"){
      for(let i=0;i<6;i++){
        const q=(t-1.16-i*.065)/.56;
        if(q>0&&q<1){
          const px=ax-27+i*8,py=y-20-q*(48+i%3*8);
          c.save();c.globalAlpha=Math.sin(Math.PI*q);line([[px,py+5],[px+2,py]],"#ffe2a0",1.7);c.restore();
        }
      }
    }
    if(id==="022"&&hit){
      const start=1.61;
      for(let i=0;i<3;i++){const u=(t-start-i*.15)/.83;if(u>=0&&u<1){c.save();c.globalAlpha=1-u;heart(ax-34+11*i,y-24-75*u,7);c.restore();}}
    }
    if(id==="011"){burst("dust",.50,.51,x,y-8,155);burst("dust",1.86,.57,x,y-8,133);}
    if(incoming&&t>=.94){
      const level=y-71-(miss?80:0),px=target-57-1800*(t-.94);
      if(miss||t<intercept){if(px>-50)bolt(px,level,Math.PI,1,true);}
      else{
        contactSpark(id==="013"?"parry":"hit",t-intercept,shieldEdge,level,110,.24);
        if(id==="013"){
          if(t<reflected)bolt(shieldEdge+1800*(t-intercept),level,0,1,true);
          contactSpark("hit",t-reflected,target-15,level,98,.28);
        }
      }
    }
    if(shot){
      if(t>=shot.start&&(miss||shot.age<0)){
        const age=t-shot.start,px=shot.x+shot.vx*age,py=shot.y+shot.vy*age;
        if(px<1020&&py<420)bolt(px,py,shot.angle,1,true);
      }
      if(!miss){
        contactSpark(block?"parry":"hit",shot.age,shot.contactX+shot.targetRecoil,shot.contactY,id==="041"?122:98,block?.26:.28);
        if(block&&shot.age>=0&&shot.age<.25){
          const q=shot.age,vx=-shot.vx*.21,vy=-210;
          bolt(shot.contactX+vx*q,shot.contactY+vy*q+600*q*q,Math.atan2(vy+1200*q,vx),1-q/.25);
        }
      }
      if(block&&t>shot.start-.2)shield(target-34,shot.contactY,50);
    }
    if(id==="020"&&!miss){contactSpark("parry",t-contact,x+72,y-67,100,.18);contactSpark("hit",t-contact-.04,x+73,y-65,100,.26);}
    if(melee){
      if(id==="022")burst("aura",.30,.70,x,y-52,148);
      if(id==="021")burst("charge",.42,.63,x+25,chest,110);
      burst("dust",1,.57,x+34,y-8,id==="023"?166:103);
      burst("slash",1.51,.32,ax+42,chest,id==="021"?155:103);
      if(block&&t>1.19&&t<2.1)shield(target-31,chest,55);
      if(!miss)burst(block?"parry":"hit",contact,.46,id==="023"?target-7:target-16,chest,id==="021"?158:109);
    }
    if(id==="032"){
      burst("charge",.26,.43,x+22,chest,94);
      if(!miss){burst("dust",contact,.59,trapX+35,y-3,147);contactSpark("hit",t-contact-.03,trapX+45,y-25,98,.26);}
    }
    if(sun){
      window.sunFX.render(s,t,sun);
      if(block&&t>1.23&&t<contact+.68)shield(target-31,chest,55);
    }else if(id==="040"){
      burst("charge",.45,.79,x+20,y-98,158);
      const end=miss?1040:target-(block?30:0), gripX=x+32, gripY=y-67;
      const endY=miss?y-108:chest;
      if(t>=1.32&&t<2.06){
        // The original cel's blade runs from (181,135) to (245,118) in 256 px.
        const u=clamp((t-1.32)/.30), fade=1-ramp(t,1.68,2.06);
        const front=gripX+38+(end-gripX-38)*u;
        const tail=gripX+(front-gripX)*ramp(t,1.63,2.06);
        const bladeY=px=>gripY+(endY-gripY)*((px-gripX)/(end-gripX))
          -12*Math.sin(Math.PI*clamp((px-gripX)/96))*(1-clamp((px-gripX)/96));
        const span=front-tail, shoulder=front-Math.min(span*.33,47);
        function facet(top,bottom,fill,offset=0){
          const points=[[tail,bladeY(tail)+offset],[tail+span*.22,bladeY(tail+span*.22)-top*.7+offset],
            [shoulder,bladeY(shoulder)-top+offset],[front,bladeY(front)+offset],
            [shoulder-5,bladeY(shoulder)+bottom+offset],[tail+span*.17,bladeY(tail+span*.17)+bottom*.38+offset]];
          c.beginPath();points.forEach(([px,py],i)=>i?c.lineTo(px,py):c.moveTo(px,py));c.closePath();c.fillStyle=fill;c.fill();
        }
        c.save();c.globalAlpha=fade*.38; c.shadowColor="#ffae25"; c.shadowBlur=16;
        facet(17,12,"#ffc14b",3);c.shadowBlur=0;c.globalAlpha=fade;
        facet(12,9,"#ec8126");facet(9,4,"#ffda72");facet(4,1,"#fff9d2");
        c.restore();
      }
      if(block&&t>1.23&&t<2.04)shield(target-31,chest,55);
      if(!miss)burst(block?"parry":"hit",1.62,.51,end,endY,165);
    }
    if(id==="041"&&held){const u=ramp(t,.42,1.15);c.save();c.beginPath();c.rect(0,0,960,y+2);c.clip();art("palisade",x+41,y+(146*331/408)*(.5-u),146);c.restore();burst("dust",.54,.72,x+42,y-5,192);}
    if(id==="042")burst("aura",.42,.93,x,y-62,200);
  };
})();

