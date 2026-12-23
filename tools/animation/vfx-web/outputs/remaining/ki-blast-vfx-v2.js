/* Visual layers for the single ki projectile. All inputs come from the stage adapter. */
(() => {
  const query = new URLSearchParams(location.search);
  if (query.get('id') !== '113' || query.get('effect') === 'legacy') return;
  const previous = window.kiBlastFX;
  const clamp = x => Math.max(0, Math.min(1, x));
  const smooth = x => { x = clamp(x); return x*x*(3-2*x); };
  const tau = 2*Math.PI;
  const random = n => {
    const value = Math.sin(n*23.719+13.37)*45316.17;
    return value-Math.floor(value);
  };
  let volume;
  try { volume = window.makeKiBlastVolume(); }
  catch (error) { console.warn('113 volume shader:', error.message); }

  function path(c, color, shape) {
    c.fillStyle = color;
    c.beginPath();
    shape(c);
    c.closePath();
    c.fill();
  }
  function glow(c,x,y,r,strength) {
    if (strength <= 0 || r < 1) return;
    const g = c.createRadialGradient(x,y,0,x,y,r);
    g.addColorStop(0,`rgba(255,233,145,${strength})`);
    g.addColorStop(.49,`rgba(255,157,30,${strength*.31})`);
    g.addColorStop(1,'rgba(255,91,10,0)');
    c.fillStyle = g;
    c.fillRect(x-r,y-r,2*r,2*r);
  }
  function flash(c, age, sx, sy) {
    const light = 1-smooth(age);
    if (light <= 0) return;
    c.save();
    c.scale(sx,sy);
    c.globalAlpha *= light;
    path(c,'#ffe05d',p=>{
      p.moveTo(-53,5);p.quadraticCurveTo(-14,-3,-8,-10);p.lineTo(-22,-38);
      p.quadraticCurveTo(-1,-18,4,-38);p.lineTo(11,-18);p.lineTo(46,-32);
      p.quadraticCurveTo(20,-9,18,-4);p.lineTo(64,1);
      p.quadraticCurveTo(20,8,13,15);p.lineTo(30,37);p.lineTo(5,23);
      p.lineTo(-3,42);p.quadraticCurveTo(-8,11,-53,5);
    });
    c.scale(.65,.58);
    path(c,'#fffce9',p=>{
      p.moveTo(-56,5);p.quadraticCurveTo(-8,-6,4,-28);
      p.quadraticCurveTo(13,-7,43,-2);p.quadraticCurveTo(13,8,8,23);
      p.quadraticCurveTo(-9,8,-56,5);
    });
    c.restore();
  }
  function sheet(c, age) {
    const a = 1-smooth((age-.079)/.105);
    if (a<=0) return;
    const spread = .31+.77*(1-Math.exp(-age*36));
    c.save();
    c.scale(spread,spread);
    c.translate(age*56,-age*34);
    c.globalAlpha *= a;
    // A broad shaded underside, with an opening torn into its leading face.
    path(c,'#4c2829',p=>{
      p.moveTo(-119,-24);p.bezierCurveTo(-106,-86,-22,-117,51,-77);
      p.bezierCurveTo(78,-62,96,-32,108,1);p.lineTo(79,-19);
      p.lineTo(84,-1);p.bezierCurveTo(51,-20,28,-45,1,-48);
      p.bezierCurveTo(-43,-60,-90,-62,-119,-24);
    });
    path(c,'#ff9828',p=>{
      p.moveTo(-128,-29);p.bezierCurveTo(-109,-100,-17,-121,48,-90);
      p.lineTo(34,-90);p.bezierCurveTo(75,-77,94,-48,111,-15);
      p.lineTo(79,-40);p.lineTo(85,-24);p.bezierCurveTo(53,-49,18,-64,-13,-69);
      p.bezierCurveTo(-41,-74,-58,-70,-82,-62);p.lineTo(-62,-66);
      p.bezierCurveTo(-92,-56,-110,-44,-128,-29);
    });
    path(c,'#ffe475',p=>{
      p.moveTo(-126,-31);p.bezierCurveTo(-101,-102,-21,-114,37,-92);
      p.bezierCurveTo(66,-80,83,-56,100,-32);p.lineTo(63,-55);
      p.lineTo(76,-55);p.bezierCurveTo(38,-76,15,-81,-9,-79);
      p.lineTo(6,-87);p.bezierCurveTo(-56,-89,-99,-62,-126,-31);
    });
    path(c,'#fff4bc',p=>{
      p.moveTo(-109,-53);p.bezierCurveTo(-70,-106,-10,-105,35,-91);
      p.bezierCurveTo(-16,-101,-68,-89,-109,-53);
    });
    c.restore();
  }
  function frontTear(c,age) {
    const opacity = 1-smooth((age-.048)/.087);
    if(opacity<=0) return;
    const distance = 7+age*170;
    c.save();
    c.translate(distance,age*95);
    c.globalAlpha *= opacity;
    path(c,'#993a22',p=>{
      p.moveTo(22,32);p.quadraticCurveTo(43,34,68,14);
      p.lineTo(61,29);p.lineTo(72,24);p.quadraticCurveTo(54,48,22,32);
    });
    path(c,'#ffd36a',p=>{
      p.moveTo(20,30);p.quadraticCurveTo(43,32,69,12);
      p.lineTo(56,29);p.quadraticCurveTo(38,39,20,30);
    });
    path(c,'#ffab37',p=>{
      p.moveTo(-27,32);p.quadraticCurveTo(-16,48,-5,47);
      p.lineTo(-21,45);p.lineTo(-31,36);
    });
    c.restore();
  }
  const sparks = Array.from({length:76},(_,i)=>{
    const angle = i*2.39996+(random(i+2)-.5)*.52;
    return {
      angle, late:i>=28, delay:i<28?random(i+4)*.045:.085+random(i+11)*.13,
      speed:85+random(i+9)*430, life:.12+random(i+31)*.27,
      size:1.1+random(i+17)*(i<28?3.2:2.4), bend:(random(i+54)-.5)*19,
      tint:['#ff7724','#ffba45','#ffe79f'][i%3]
    };
  });
  function particles(c, age, blocked) {
    for (const s of sparks) {
      const t=age-s.delay;
      if (t<=0 || t>=s.life) continue;
      const u=t/s.life, a=s.angle;
      const distance=(s.late?38:20)+s.speed*t*(1-.37*u);
      if(!s.late && distance<42 && age>.027) continue;
      const x=Math.cos(a)*distance+t*52, y=Math.sin(a)*distance*.79+s.bend*u+19*u*u;
      const len=s.size*(s.late?2.5:5.2)*(1-.68*u);
      c.save();
      c.translate(blocked? -Math.abs(x)*1.4:x,y);
      c.rotate(blocked?Math.atan2(y,-Math.abs(x)):a);
      c.globalAlpha *= smooth(t/.016)*(1-u)**.83;
      path(c,s.tint,p=>{
        p.moveTo(-len,0);p.lineTo(-s.size,-s.size*.48);
        p.lineTo(s.size,0);p.lineTo(-s.size*.7,s.size*.55);
      });
      c.restore();
    }
  }
  const fx = {
    charge(c,{x,y,t,amount}) {
      const radius=2+10*amount;
      c.save();
      glow(c,x,y,radius*2.8,.4*amount);
      c.translate(x,y);
      c.scale(.89+.11*amount,1);
      // Inward filaments, briefly visible outside the palm, then consumed by the core.
      for(let i=0;i<6;i++){
        const phase=(t*6+i*.173)%1, angle=i*2.39996;
        const r=radius+18*(1-phase), length=6*phase;
        c.save();c.rotate(angle);
        c.globalAlpha=amount*Math.sin(phase*Math.PI)*.82;
        path(c,i%2?'#ffbc34':'#fff2a2',p=>{
          p.moveTo(r+length,0);p.quadraticCurveTo(r,2,r-2,0);p.lineTo(r-1,-1);
        });
        c.restore();
      }
      c.fillStyle='#ffa315';c.beginPath();c.ellipse(0,0,radius,radius*.89,0,0,tau);c.fill();
      c.fillStyle='#fffbcf';c.beginPath();c.ellipse(1,-.5,radius*.74,radius*.68,0,0,tau);c.fill();
      c.restore();
    },
    projectile(c,{x,y,dir,age,distance}) {
      c.save();c.translate(x,y);c.scale(dir,1);
      c.beginPath();c.rect(-distance-4,-58,distance+64,116);c.clip();
      glow(c,-1,0,38,.54);
      const flex=1.7*Math.sin(age*56);
      path(c,'#ff9419',p=>{
        p.moveTo(-69,3);p.lineTo(-34,-4);p.lineTo(-54,-14-flex);p.lineTo(-16,-13);
        p.bezierCurveTo(2,-25,19,-13,18,0);p.bezierCurveTo(16,17,-1,24,-19,13);
        p.lineTo(-49,19);p.lineTo(-34,9);p.lineTo(-62,11);
      });
      path(c,'#ffde45',p=>{
        p.moveTo(-61,2);p.quadraticCurveTo(-30,-5,-26,-10);p.lineTo(-37,-13-flex);
        p.bezierCurveTo(8,-23,17,-9,17,1);p.bezierCurveTo(13,18,-8,19,-24,11);p.lineTo(-43,13);
      });
      path(c,'#fffde7',p=>{
        p.moveTo(-37,1);p.bezierCurveTo(-23,-3,-14,-13,0,-13);p.bezierCurveTo(17,-15,21,7,8,11);
        p.bezierCurveTo(-5,19,-23,7,-37,1);
      });
      c.restore();
    },
    muzzle(c,{x,y,dir,age}) {
      if(age<0 || age>.082) return;
      c.save();c.translate(x,y);c.scale(dir,1);
      glow(c,0,0,37,.53*(1-age/.082));
      flash(c,age/.082,.58,.75);c.restore();
    },
    impact(c, params) {
      const {x,y,ground,dir,age,blocked} = params;
      if(age<0 || age>=.48) return;
      if(!volume || !volume.draw(blocked?age*1.3:age)) {
        window.kiBlastRenderer = 'Canvas 回退';
        previous.impact(c,params);
        return;
      }
      window.kiBlastRenderer = 'WebGL2 体积爆发';
      c.save();c.translate(x,y);c.scale(dir,1);
      const warm = 1-smooth((age-.06)/.22);
      glow(c,0,0,125,.43*warm);
      c.save();c.translate(0,ground-y);c.scale(1,.16);glow(c,0,0,113,.31*warm);c.restore();
      if(blocked) c.scale(.56,.78);
      if(!blocked) sheet(c,age);
      c.drawImage(volume.canvas,-96,-96);
      if(!blocked) frontTear(c,age);
      flash(c,age/.095,blocked?.55:1.07,blocked?1.09:.85);
      particles(c,age,blocked);
      c.restore();
    }
  };
  window.kiBlastFX=fx;
  window.kiBlastRenderer=volume?'WebGL2 体积爆发':'Canvas 回退';
})();
