// 122. All cues are sampled at absolute age so seeking cannot duplicate trails.
(()=>{
  if(new URLSearchParams(location.search).get('id')!=='122')return;
  const air=window.makeVfxSpriteParticles({tint:[.98,1,1,1]});
  const events={ready:0,brace:.24,rise:.52,accelerate:.69,climb:.95,hover:1.22,still:1.65,end:4};
  const masks=new WeakMap(),hidden=new Set(['shot']);
  const clamp=x=>Math.min(1,Math.max(0,x));
  const smooth=x=>clamp(x)**2*(3-2*clamp(x));
  const rand=i=>{const v=Math.sin(i*73.49+22.1)*32437.87;return v-Math.floor(v)};
  function shadow(ctx,art,x,y,h,dir){
    // Only the ground projection is sheared. The visible fighter is always the original frame.
    if(!masks.has(art)){
      const canvas=document.createElement('canvas');
      canvas.width=art.naturalWidth;canvas.height=art.naturalHeight;
      const mask=canvas.getContext('2d');
      mask.drawImage(art,0,0);mask.globalCompositeOperation='source-in';
      mask.fillStyle='#162633';mask.fillRect(0,0,canvas.width,canvas.height);
      masks.set(art,canvas);
    }
    const u=clamp(h/100);
    ctx.save();
    ctx.globalAlpha=.64-.13*u;
    ctx.translate(x-h*.22,y-h*.06);
    ctx.transform(dir*(.92-.12*u),0,.32,.225,0,0);
    ctx.filter='blur(' + (.38+.59*u) + 'px)';
    ctx.drawImage(masks.get(art),-75.6,-150.78,151.2,151.2);
    ctx.restore();
  }
  function gust(ctx,x,foot,age,front){
    if(age<0||age>.72||hidden.has('air'))return;
    for(let i=0;i<32;i++){
      const seed=i*17,azimuth=i*2.399963;
      if((Math.sin(azimuth)>0)!==front)continue;
      const birth=.045+rand(seed)*.435;
      const u=(age-birth)/(.107+rand(seed+1)*.109);
      if(u<=0||u>=1)continue;
      const r=37+rand(seed+2)*36;
      const dx=Math.cos(azimuth)*r;
      const y=foot-133+rand(seed+3)*48+u*(77+rand(seed+4)*62);
      const length=(10+rand(seed+5)*24)*Math.sin(Math.PI*u)**.55;
      const light=.73*Math.sin(Math.PI*u)*smooth((.71-age)/.18);
      const angle=Math.PI/2-dx*.0017;
      air.emit(x+dx*(.82+.31*u),y,length,1.15+rand(seed+6)*1.5,angle,light,u,0,1);
      if(i%4===0)air.emit(x+dx*(.82+.31*u)+3.6,y-8,length*.68,1,angle,light*.67,u,0,1);
    }
    air.composite(ctx);
  }
  function skim(ctx,x,y,age){
    // Short, detached wisps at the release point. No continuous jet in hover.
    if(age<.035||age>.39||hidden.has('skim'))return;
    for(let i=0;i<15;i++){
      const side=i%2?1:-1;
      const u=(age-.035-.08*rand(i))/(.15+.12*rand(i+35));
      if(u<=0||u>=1)continue;
      const d=10+(1-(1-u)**2)*(31+rand(i+20)*55);
      const alpha=.53*Math.sin(u*Math.PI);
      air.emit(x+side*d,y-2-6*rand(i+13)-u*u*10,8+rand(i+11)*21,1.2+3*rand(i+31),
        -side*u*.26,alpha,u,2,.75,rand(i+61));
    }
    air.composite(ctx);
  }
  function draw(s,t,art,pose,shot){
    const {ctx:c,x,y,target}=s,dir=target>x?1:-1;
    const age=t-events.rise;
    const h=smooth(age/(events.hover-events.rise))*(89+4*Math.sin((t-events.hover)*3));
    s.effectEvents=events;
    if(!hidden.has('shadow'))shadow(c,art,x,y,h,dir);
    skim(c,x,y,age);
    gust(c,x,y-h,age,false);
    pose(y-h);
    gust(c,x,y-h,age,true);
    if(!hidden.has('shot')){
      const dist=(t-1.55)*520;
      const px=target-dir*(36+dist);
      if(dist>=0&&px>=-35&&px<=995)shot(px,y-68,dist);
    }
  }
  window.flightFX={draw,hidden,eventsRise:events.rise};
})();
