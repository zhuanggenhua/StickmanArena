/* 113 pure VFX. Input positions are stage pixels; no actor assets or poses. */
(()=>{
  const TAU=Math.PI*2, clamp=x=>Math.max(0,Math.min(1,x));
  const smooth=x=>{x=clamp(x);return x*x*(3-2*x);};
  const hash=n=>{const x=Math.sin(n*127.1+17.7)*43758.5453;return x-Math.floor(x);};
  const layer=document.createElement('canvas');layer.width=layer.height=384;
  const ink=layer.getContext('2d');
  function glow(c,x,y,r,alpha){
    const g=c.createRadialGradient(x,y,0,x,y,r);
    g.addColorStop(0,`rgba(255,232,134,${alpha})`);g.addColorStop(.4,`rgba(255,167,22,${alpha*.4})`);g.addColorStop(1,'rgba(255,130,12,0)');
    c.fillStyle=g;c.fillRect(x-r,y-r,r*2,r*2);
  }
  function petal(c,x,y,rx,ry,a,color){
    c.save();c.translate(x,y);c.rotate(a);c.scale(rx,ry);c.fillStyle=color;c.beginPath();
    c.moveTo(-.97,.05);c.bezierCurveTo(-1.2,-.48,-.55,-1.06,-.09,-.84);
    c.bezierCurveTo(.28,-1.13,1.08,-.62,.91,-.08);c.bezierCurveTo(1.2,.37,.35,1.09,-.09,.76);
    c.bezierCurveTo(-.65,1.08,-1.14,.57,-.97,.05);c.fill();c.restore();
  }
  function ribbon(c,age,angle,sx,sy){
    if(age<=0)return;
    const grow=1-Math.exp(-age/.014),life=1-smooth((age-.045)/.13);
    if(life<=0)return;
    c.save();c.rotate(angle);c.scale(sx*grow,sy*grow);c.globalAlpha*=life;
    function shape(color,dy){
      c.save();c.translate(0,dy);c.fillStyle=color;c.beginPath();c.moveTo(-111,-22);
      c.bezierCurveTo(-108,-86,-26,-121,37,-91);c.lineTo(77,-92);c.lineTo(53,-78);
      c.bezierCurveTo(86,-61,106,-42,113,-11);c.lineTo(81,-35);c.lineTo(83,-15);
      c.bezierCurveTo(49,-53,15,-76,-22,-75);c.bezierCurveTo(-60,-75,-83,-58,-95,-36);
      c.lineTo(-83,-34);c.closePath();c.fill();c.restore();
    }
    shape('#4c2926',6);shape('#ff8d20',0);
    c.scale(.96,.94);shape('#ffe057',-4);c.scale(.98,.96);shape('#fff9c8',-5);c.restore();
  }
  const fx={
    charge(c,{x,y,t,amount=1}){
      c.save();glow(c,x,y,29,amount*.25);c.translate(x,y);c.scale(1+.04*Math.sin(t*32),1);
      petal(c,0,0,14,13,t*2,'#ffae18');petal(c,1,-1,11,10,t*2,'#ffe45f');
      petal(c,1,-1,7,8,t*2,'#ffffed');c.restore();
    },
    projectile(c,{x,y,dir,age,distance}){
      c.save();c.translate(x,y);c.scale(dir,1);
      c.beginPath();c.rect(-Math.max(0,distance)-3,-70,1400,140);c.clip();
      glow(c,0,0,48,.32);const pulse=Math.sin(age*29)*1.4;
      for(const [s,color] of [[1,'#ff9e12'],[.8,'#ffe94f'],[.57,'#ffffed']]){
        c.save();c.scale(s,s);c.fillStyle=color;c.beginPath();c.moveTo(-73,0);
        c.quadraticCurveTo(-40,-5,-33,-13-pulse);c.lineTo(-39,-20);c.lineTo(-15,-15);
        c.bezierCurveTo(14,-28,36,-17,36,0);c.bezierCurveTo(35,19,13,27,-13,16);
        c.lineTo(-44,22);c.lineTo(-35,11);c.quadraticCurveTo(-49,5,-73,0);c.fill();c.restore();
      }
      for(let n=0;n<4;n++){
        const z=(age*8+n*.27)%1;c.globalAlpha=(1-z)*.7;c.strokeStyle='#fff4ab';c.lineWidth=1.7;
        c.beginPath();c.moveTo(-30-z*39,(n-1.5)*10);c.quadraticCurveTo(-20-z*20,(n-1.5)*7,-13,(n-1.5)*5);c.stroke();
      }c.restore();
    },
    muzzle(c,{x,y,dir,age}){
      if(age<0||age>.11)return;
      c.save();c.translate(x,y);c.scale(dir,1);c.globalAlpha=1-smooth(age/.11);glow(c,0,0,33,.35);
      c.fillStyle='#fff6af';c.beginPath();c.moveTo(-12,0);c.quadraticCurveTo(-4,-4,-3,-20);
      c.quadraticCurveTo(4,-5,23,-9);c.quadraticCurveTo(10,0,24,10);
      c.quadraticCurveTo(4,5,-3,22);c.quadraticCurveTo(-2,6,-12,0);c.fill();c.restore();
    },
    impact(c,{x,y,ground,dir,age,blocked=false}){
      if(age<0||age>=.48)return;
      const grow=1-Math.exp(-age/.015),cool=smooth((age-.095)/.30),fade=1-smooth((age-.34)/.14);
      c.save();c.translate(x,y);c.scale(dir*(blocked?.63:1),blocked?.76:1);
      glow(c,0,0,125*grow,(1-cool)*.48);
      // Distant light is attached to the contact and ground, never a new blast origin.
      c.save();c.translate(0,ground-y);c.scale(1,.18);glow(c,0,0,110*grow,(1-cool)*.24);c.restore();
      ribbon(c,age,-.23,1,1);ribbon(c,age-.012,2.6,.73,.69);
      ink.setTransform(1,0,0,1,0,0);ink.clearRect(0,0,384,384);ink.save();ink.translate(192,192);
      const lobes=[[-.4,-.54,24,27,-.5],[.19,-.64,26,24,.2],[.65,-.15,24,28,.4],[.42,.47,25,25,.2],[-.22,.58,27,22,-.2],[-.67,.07,23,26,-.3],[0,0,27,26,0]];
      const spread=(40+cool*29)*grow;
      for(let pass=0;pass<3;pass++)for(let n=0;n<lobes.length;n++){
        const [dx,dy,rx,ry,a]=lobes[n],cx=dx*spread,cy=dy*spread;
        if(pass===0)petal(ink,cx,cy,rx*grow,ry*grow,a,cool<.65?'#ff9d18':'#71351c');
        if(pass===1)petal(ink,cx-1,cy-1,rx*.94*grow,ry*.93*grow,a,cool<.75?'#ffe67c':'#ff9c20');
        if(pass===2){ink.globalAlpha=1-smooth((cool-.23)/.44);petal(ink,cx-2,cy-2,rx*.85*grow,ry*.85*grow,a,'#ffffe4');ink.globalAlpha=1;}
      }
      // Erode the SAME illuminated mass into torn fragments, instead of replacing
      // it with newly spawned grey smoke balls or a rising explosion.
      ink.globalCompositeOperation='destination-out';
      const erosion=smooth((age-.12)/.27);
      for(let n=0;n<25;n++){
        const a=hash(n+3)*TAU,r=(60+hash(n+40)*38)*(1-smooth((age-.28)/.17)*.65);
        const size=Math.max(0,erosion*(35+hash(n+19)*50)-hash(n+7)*10);
        if(size>0)petal(ink,Math.cos(a)*r,Math.sin(a)*r,size,size*.7,a,'#000');
      }
      ink.restore();ink.globalCompositeOperation='source-over';c.globalAlpha=fade;c.drawImage(layer,-192,-192);
      // Asymmetric radial streaks inherit fixed bearings; no orbital motion.
      for(let n=0;n<34;n++){
        const life=clamp((age-hash(n+81)*.04)/(.20+hash(n+55)*.16));
        const a=hash(n+29)*TAU,r=(22+(45+hash(n+23)*70)*(1-Math.exp(-life*3)))*grow;
        const len=(7+hash(n+17)*19)*(1-life),w=(1-life)*(1+hash(n+36)*2);
        if(r<55)continue;
        c.save();c.translate(Math.cos(a)*r,Math.sin(a)*r);c.rotate(a);c.globalAlpha=(1-life)**1.3;
        c.fillStyle=n%3?'#ffbc32':'#fff4bb';c.beginPath();c.moveTo(-len,0);c.quadraticCurveTo(-len*.3,-w,2,0);c.quadraticCurveTo(-len*.3,w,-len,0);c.fill();c.restore();
      }
      if(age>.14)for(let n=0;n<13;n++){
        const life=clamp((age-.14-hash(n+130)*.025)/.29),a=hash(n+111)*TAU;
        const r=41+life*(37+hash(n+90)*49),size=(4+hash(n+93)*6)*(1-life);
        if(life<=0||life>=1)continue;
        c.save();c.translate(Math.cos(a)*r,Math.sin(a)*r);c.rotate(a);
        c.globalAlpha=(1-life)**.65;c.fillStyle=n%3?'#ffba2e':'#ffe79b';
        c.beginPath();c.moveTo(-size*2,0);c.quadraticCurveTo(-size,-size*.8,size*.7,0);
        c.quadraticCurveTo(-size,size*.45,-size*2,0);c.fill();c.restore();
      }
      c.restore();
    }
  };
  window.kiBlastFX=fx;
})();
