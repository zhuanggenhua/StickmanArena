/* 113 emitters; shared renderer owns materials and viewport placement. */
(() => {
  const query = new URLSearchParams(location.search);
  if (!['113','121'].includes(query.get('id'))) return;
  const impactScale=query.get('impactSize')==='wide'||query.get('id')==='121'?2.2:1;
  const clamp = x => Math.min(1,Math.max(0,x));
  const smooth = x => { x=clamp(x); return x*x*(3-2*x); };
  const drag = (time,k) => -Math.expm1(-k*time)/k;
  const random = i => {
    const value=Math.sin(29.799*i+19.317)*43758.55;
    return value-Math.floor(value);
  };
  const glowType=3, stripType=2, plasmaType=1, sparkType=0, flareType=4;
  const splashes=[
    {angle:-.52,length:115,width:20,delay:.012,lifetime:.150,root:[12,-5]},
    {angle:-2.12,length:44,width:12,delay:.004,lifetime:.105,root:[-12,-7]},
    {angle:.12,length:65,width:15,delay:.025,lifetime:.110,root:[15,4]},
    {angle:1.05,length:55,width:18,delay:.025,lifetime:.150,root:[15,17]},
    {angle:2.20,length:42,width:13,delay:.030,lifetime:.130,root:[-17,16]},
    {angle:2.72,length:40,width:6,delay:.006,lifetime:.100,root:[-8,9]}
  ];
  const burst = Array.from({length:114},(_,i)=>({
    angle:i*2.39996+(random(i+9)-.5)*.55,
    delay:i<38?random(i+20)*.047:.105+random(i+7)*.12,
    speed:i<38?580+random(i+16)*950:139+random(i+16)*484,
    length:i<38?6+random(i+2)*20:3+random(i+2)*11,
    width:.62+random(i+27)*(i<38?1.9:1.35),
    connects:i<6?i:-1,
    lifetime:.100+random(i+12)*(i<38?.145:.22),seed:random(i+44)
  }));
  const pressure = Array.from({length:14},(_,i)=>{
    const band=i<6?0:i<11?1:2;
    const angle=band===0?-2.79+(i%6)*.152:
      band===1?-1.63+(i-6)*.216:-.25+(i-11)*.192;
    return {
      angle:angle+(random(i+10)-.5)*.115,
      launch:.006+(i%6)*.0027+random(i)*.012,
      speed:1330+random(i+18)*580,
      width:9+random(i+16)*(band===0?11:6),
      length:14+random(i+23)*(band===0?33:23),
      lifetime:.088+random(i+45)*.074,seed:random(i+36)
    };
  });
  let renderer, volume;
  try {
    renderer=window.makeVfxSpriteParticles();
    volume=window.makeKiBlastVolume();
  } catch (error) {
    console.warn('113 特效初始化失败:',error.message);
  }
  const params = new URLSearchParams(location.search);
  const layered = window.kiLayerFX?.enabled;
  const useFlipbook = ['113','121'].includes(params.get('id')) && params.get('hitfx') !== 'particles';
  const swept = params.get('hitfx') === 'swept';
  const sheet = new Image();
  if (useFlipbook && !layered) {
    const file = swept ? 'impact.png' : 'open-shell.png';
    const url = new URL('art/ki-impact-flipbook/' + file, document.currentScript.src);
    url.searchParams.set('v', window.remainingRevision);
    sheet.src = url;
  }
  window.kiImpactReady = useFlipbook && !layered ? sheet.decode() : Promise.resolve();
  // End time, source rectangle and its contact point. Keep the wide third
  // drawing intact where it extends into the empty gutter of the second cell.
  const impactFrames = swept ? [
    [32,0,0,724,362,394,194], [62,724,0,724,362,295,192],
    [111,1448,0,724,362,236,193], [169,0,362,724,362,231,196],
    [248,724,362,724,362,226,194], [385,1448,362,724,362,226,194]
  ] : [
    [32,0,0,500,512,255,316], [58,500,0,452,512,239,304],
    [109,952,0,584,512,298,302], [175,0,512,500,512,270,277],
    [257,500,512,500,512,245,279], [385,1000,512,536,512,254,279]
  ];
  function drawImpactCell(ctx, index, opacity) {
    const [, left, top, width, height, pivotX, pivotY] = impactFrames[index];
    ctx.save();
    ctx.scale(.47, .47);
    ctx.globalAlpha *= opacity;
    ctx.drawImage(sheet, left, top,
      width, height, -pivotX, -pivotY, width, height);
    ctx.restore();
  }
  function drawImpactSheet(ctx, age) {
    const ms = age * 1000;
    const index = impactFrames.findIndex(([end]) => ms < end);
    if (index < 0) return;
    const start = index ? impactFrames[index - 1][0] : 0;
    const fade = index === 5 ? 1 - smooth((ms - start) / (385 - start)) : 1;
    // Preserve the sharp first contact. Overlap only the cooling exposures,
    // letting the glowing cracks show through before the white core disappears.
    const overlap = swept ? 0 : [0, 0, 0, 36, 25, 45][index];
    if (ms < start + overlap) {
      const mix = smooth((ms - start) / overlap);
      drawImpactCell(ctx, index - 1, 1 - mix);
      drawImpactCell(ctx, index, mix * fade);
    } else {
      drawImpactCell(ctx, index, fade);
    }
  }
  window.kiBlastRenderer=window.kiLayerFX?.atlasEnabled ? '生成冲击片序列 · 独立亮核与实例粒子' : window.kiLayerFX?.meshEnabled ? '网格冲击带 · 滚动遮罩与独立亮暗裁剪' : layered ? '独立弹体、亮核、冲击片与烟屑 · 粒子叠加' : useFlipbook && renderer ? '生图命中序列 · WebGL2 粒子' : renderer
    ? volume?'WebGL2 粒子与体积核心':'WebGL2 粒子'
    : '粒子渲染不可用 · 需要 WebGL2';
  function active(){
    if (!renderer || renderer.lost()){
      window.kiBlastRenderer='粒子渲染不可用 · 需要 WebGL2';
      return false;
    }
    return true;
  }
  function charge(ctx,{x,y,t,amount}){
    if (!active()) return;
    const r=3+amount*10;
    ctx.save();ctx.translate(x,y);
    renderer.emit(0,0,r*3,r*3,0,.42*amount,0,glowType,.72);
    for(let i=0;i<17;i++){
      const phase=(t*(4+random(i)*3)+random(i+44))%1;
      const a=i*2.39996, d=r+14*(1-phase)+16*(1-phase)**2;
      renderer.emit(Math.cos(a)*d,Math.sin(a)*d,2.5+phase*6,1.25,a,
        Math.sin(phase*Math.PI)*amount*.86,phase,sparkType,.81,random(i));
    }
    renderer.emit(0,0,r,r,0,1,0,plasmaType,.86,.53);
    renderer.composite(ctx);ctx.restore();
  }
  function projectile(ctx,{x,y,dir,age,distance}){
    if(layered) {
      window.kiLayerFX.projectile(ctx,{x,y,dir,age,distance});
      return;
    }
    if(!active()) return;
    ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
    renderer.emit(0,0,40,28,0,.45,0,glowType,.74);
    for(let i=0;i<39;i++){
      const life=(random(i+61)+age*(2.7+random(i)*2.4))%1;
      const d=11+51*life;
      if(d>distance+5)continue;
      const yy=(random(i+2)*2-1)*(6+life*15);
      const heat=.96-life*.46;
      renderer.emit(-d,yy,4+11*life,1.15+random(i+7)*3.2,
        yy*-.010,smooth(life/.09)*(1-life*.81)*.89,life,sparkType,heat,random(i+20));
    }
    renderer.emit(-6,0,29,17,0,1,0,plasmaType,.83,.3);
    renderer.emit(1,0,19,13,0,1,0,plasmaType,1,.26);
    renderer.composite(ctx);ctx.restore();
  }
  function muzzle(ctx,{x,y,dir,age}){
    if(layered && window.kiLayerFX.hidden.has('muzzle'))return;
    if(age<0||age>.10||!active())return;
    ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
    const u=age/.10, opacity=1-smooth(u);
    renderer.emit(2,0,43,39,0,opacity*.68,u,glowType,.84);
    renderer.emit(5,0,19,13,0,opacity,u,plasmaType,.94,.42);
    for(let i=0;i<12;i++){
      const a=i*2.39996, d=4+drag(age,9)*(158+random(i+29)*440);
      renderer.emit(Math.cos(a)*d,Math.sin(a)*d,6+random(i+3)*13,1.8,a,
        opacity,u,sparkType,.80+random(i)*.14,random(i+7));
    }
    renderer.composite(ctx);ctx.restore();
  }
  function drawSplash(ctx,age){
    if(!window.kiLayerFX?.atlasEnabled || window.kiLayerFX.hidden.has('splash'))return;
    for(const p of splashes){
      const t=age-p.delay;
      if(t<0||t>=p.lifetime)continue;
      const u=t/p.lifetime, opening=1-Math.exp(-t/.012);
      const cooling=1-smooth((u-.43)/.57);
      const root=9+Math.max(0,u-.54)*92;
      const head=24+p.length*opening*(1-.50*smooth((u-.39)/.61));
      const length=Math.max(0,head-root),middle=(root+head)*.5;
      const xx=p.root[0]+Math.cos(p.angle)*middle,yy=p.root[1]+Math.sin(p.angle)*middle;
      const width=p.width*(.75+.25*opening)*cooling;
      renderer.emit(xx,yy,length*.55,width*2.0,p.angle,.22*cooling,u,glowType,.98);
      renderer.emit(xx,yy,length*.5,width,p.angle,cooling,u,flareType,1);
    }
    renderer.composite(ctx);
  }
  function impactBack(ctx,{x,y,ground,dir,age,blocked}){
    if(!window.kiLayerFX?.atlasEnabled || blocked || age<0 || age>=.48 || !active())return;
    ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
    ctx.scale(impactScale,impactScale);
    const initial=1-smooth(age/.125);
    renderer.emit(0,(ground-y)*.94/impactScale,100,13,0,.34*initial,0,glowType,.58);
    renderer.emit(0,0,104,88,0,.55*initial,0,glowType,.83);
    renderer.composite(ctx);
    window.kiLayerFX.impactRear(ctx,age,drawSplash);
    ctx.restore();
  }
  function impact(ctx,{x,y,ground,dir,age,blocked}){
    if(age<0||age>=.48)return;
    const generatedHit = useFlipbook && !blocked;
    if (!active()) {
      if (generatedHit) {
        ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
        if(window.kiLayerFX?.atlasEnabled)ctx.scale(impactScale,impactScale);
        if(layered) window.kiLayerFX.impact(ctx,age);
        else drawImpactSheet(ctx,age);
        ctx.restore();
        window.kiBlastRenderer='生图命中序列 · WebGL2 粒子不可用';
      }
      return;
    }
    ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
    if(window.kiLayerFX?.atlasEnabled&&!blocked)ctx.scale(impactScale,impactScale);
    const initial=1-smooth(age/.125);
    const large=blocked?.57:1;
    if(!window.kiLayerFX?.atlasEnabled || blocked){
      renderer.emit(0,(ground-y)*.94,100*large,13,0,.34*initial,0,glowType,.58);
      renderer.emit(0,0,104*large,88*large,0,.55*initial,0,glowType,.83);
    }
    if(!blocked && !generatedHit)for(const p of pressure){
      const t=age-p.launch;
      if(t<=0||t>=p.lifetime)continue;
      const u=t/p.lifetime, r=21+p.speed*drag(t,14);
      const angle=p.angle+u*(p.seed-.5)*.35;
      renderer.emit(Math.cos(angle)*r+age*86,Math.sin(angle)*r*.83,
        p.length*(.88+u*.39),p.width*(1-u*.65),angle+Math.PI/2,
        smooth(t/.011)*(1-smooth((u-.46)/.54))*.95,u,stripType,.96-u*.19,p.seed);
    }
    renderer.composite(ctx);
    if (generatedHit) {
      if(window.kiLayerFX?.atlasEnabled)window.kiLayerFX.impactFront(ctx,age);
      else if(layered) window.kiLayerFX.impact(ctx,age,drawSplash);
      else drawImpactSheet(ctx,age);
    }else if (volume?.draw(blocked?age*1.26:age)){
      ctx.save();ctx.scale(large,blocked?.77:1);
      ctx.drawImage(volume.canvas,-96,-96);ctx.restore();
    }else{
      renderer.emit(0,0,31*large,24*large,0,initial,age/.48,plasmaType,.91,.86);
    }
    for(const p of burst) {
      if(layered && window.kiLayerFX.hidden.has('sparks'))break;
      const time=age-p.delay;
      if(time<=0||time>=p.lifetime)continue;
      const warm=window.kiLayerFX?.atlasEnabled && p.delay>.1 && !blocked;
      const u=time/p.lifetime, distance=(warm?84:p.delay>.1?34:23)+p.speed*drag(time,7.6);
      const connection=window.kiLayerFX?.meshEnabled && !window.kiLayerFX?.atlasEnabled && p.connects>=0 && !blocked;
      const angle=connection?[-.58,-2.10,2.65,.22,1.36,-2.86][p.connects]:p.angle;
      const vx=Math.cos(angle);
      const px=blocked?-Math.abs(vx)*distance*.95:vx*distance+time*58;
      const py=Math.sin(angle)*distance*.91+time*time*126;
      const a=blocked?Math.atan2(py,px):angle;
      const length=connection?(p.connects===0?46:p.connects===1?27:13):p.length;
      const width=connection?(p.connects===0?4:1.7):warm?Math.max(1.2,p.width):p.width;
      renderer.emit(px,py,length*(1-u*.67),width*(1-u*.50),a,
        smooth(time/.014)*(1-u)**.79,u,sparkType,warm?.47-u*.30:.95-u*.52,p.seed);
    }
    renderer.composite(ctx);ctx.restore();
  }
  window.kiBlastFX={charge,projectile,muzzle,impact,impactBack};
})();
