/* Generated textures and independent event-relative tracks for 113. */
(() => {
  const params = new URLSearchParams(location.search);
  const enabled = ['113','121'].includes(params.get('id')) && (!params.has('hitfx') || ['layers','mesh'].includes(params.get('hitfx')));
  const meshEnabled = enabled && params.get('hitfx')!=='layers';
  const atlasEnabled = meshEnabled && !params.has('hitfx');
  const root = new URL('art/ki-impact-flipbook/', document.currentScript.src);
  const images = {};
  const tracks = {
    core: meshEnabled
      ? {sheet:'core-burst',row:0,delay:0,ends:[.021,.042,.084,.128,.170,.215,.267,.310],scale:.38,pivot:[221.75,221.75],fade:.043}
      : {sheet:'impact-folds',row:0,delay:0,ends:[.026,.086,.154,.235],scale:.52,pivot:[220,230],fade:.050},
    shellBack: {sheet:'impact-folds',row:1, delay:.006, ends:[.022,.080,.142,.220], scale:.68, pivots:[[216,211],[194,224],[203,239],[220,235]], fade:.060},
    shellFront: {sheet:'impact-folds',row:1, delay:.032, ends:[.022,.080,.142,.220], scale:.42, pivots:[[216,211],[194,224],[203,239],[220,235]], rotate:2.65, opacity:.65, fade:.060},
    smoke: {row:2, delay:meshEnabled?.20:.13, ends:[.075,.16,.29], scale:.43, pivot:[209,209], fade:.09}
  };
  if(atlasEnabled){
    tracks.core={...tracks.core,scale:.34};
    const origins=[[217,237],[620,235],[1065,235],[1552,235],
      [215,678.5],[660,678.5],[1100,678.5],[1550,678.5]];
    // The generated shapes straddle nominal grid lines. Cut on transparent
    // gutters and preserve each impact origin, rather than clipping their ends.
    tracks.shellBack={sheet:'pressure-tear',row:0,delay:0,
      rects:[[0,0,399,443.5],[399,0,399,443.5],[798,0,521,443.5],[1319,0,455,443.5],
        [0,443.5,443.5,443.5],[443.5,443.5,443.5,443.5],[887,443.5,443.5,443.5],[1330.5,443.5,443.5,443.5]],
      origins,ends:[.006,.033,.066,.100,.150,.210,.270,.330],scale:.63,fade:.040};
    // Independent generated front-sheet animation, registered by its open
    // interior rather than by the bright strip's bounding box.
    tracks.shellFront={sheet:'front-pressure',columns:2,rows:2,row:0,delay:0,
      ends:[.033,.058,.150,.220],scale:.38,
      pivots:[[315.25,350],[315.25,350],[315.25,310],[315.25,310]],fade:.030};
  }
  const names=['layers','projectile-flow','impact-folds',...(meshEnabled?['core-burst']:[]),...(atlasEnabled?['front-pressure','pressure-tear']:[])];
  const texturesReady = !enabled ? Promise.resolve() : Promise.all(names.map(async name => {
    const im = images[name] = new Image();
    const url = new URL(name+'.png',root);
    url.searchParams.set('v',window.remainingRevision);
    im.src=url; await im.decode();
  }));
  window.kiLayerReady = meshEnabled && !atlasEnabled ? Promise.all([texturesReady,window.kiPressureReady]) : texturesReady;
  const hidden = new Set();
  function layer(ctx,name,age) {
    const track=tracks[name], t=age-track.delay;
    if(t<0 || hidden.has(name)) return;
    const index=track.ends.findIndex(end=>t<end);
    if(index<0) return;
    const texture=images[track.sheet||'layers'];
    const columns=track.columns??(track.sheet?4:3);
    const width=texture.naturalWidth/columns;
    const height=texture.naturalHeight/(track.rows??(track.sheet?2:3));
    const rect=track.rects?.[index];
    const origin=track.origins?.[index];
    const pivot=origin?[origin[0]-rect[0],origin[1]-rect[1]]:track.pivots?.[index]||track.pivot;
    const end=track.ends.at(-1);
    ctx.save();
    if(track.blend)ctx.globalCompositeOperation=track.blend;
    if(track.offset)ctx.translate(...track.offset);
    ctx.rotate(track.rotate||0);
    const expansion=track.expand ? .25+.75*Math.min(1,t/track.expand) : 1;
    ctx.scale(track.scale*expansion,track.scale*expansion);
    if(track.expand)ctx.globalAlpha*=Math.min(1,t/.012);
    ctx.globalAlpha*=Math.min(1,(end-t)/track.fade);
    ctx.globalAlpha*=track.opacity??1;
    const frame=track.frames?.[index]??index;
    const source=rect||[(frame%columns)*width,(track.row+Math.floor(frame/columns))*height,width,height];
    ctx.drawImage(texture,...source,-pivot[0],-pivot[1],source[2],source[3]);
    ctx.restore();
  }
  function rear(ctx,age,splash){
    if(meshEnabled && !atlasEnabled){
      if(!hidden.has('shellBack'))window.kiPressureMesh.draw(ctx,age,false);
    }else layer(ctx,'shellBack',age);
    layer(ctx,'smoke',age);
    splash?.(ctx,age);
    layer(ctx,'core',age);
  }
  function front(ctx,age){
    if(meshEnabled && !atlasEnabled){
      if(!hidden.has('shellFront'))window.kiPressureMesh.draw(ctx,age,true);
    }else layer(ctx,'shellFront',age);
  }
  window.kiLayerFX = {
    enabled, meshEnabled, atlasEnabled, tracks, hidden,
    impactRear:rear,impactFront:front,
    projectile(ctx,{x,y,dir,age,distance}) {
      if(hidden.has('projectile'))return;
      const index=Math.floor(age*48)%8;
      const image=images['projectile-flow'];
      const width=image.naturalWidth/4, height=image.naturalHeight/2;
      ctx.save();ctx.translate(x,y);ctx.scale(dir,1);
      // Clip only the unborn tail behind the palm during initial emergence.
      ctx.beginPath();ctx.rect(-Math.max(0,distance),-90,Math.max(0,distance)+100,180);ctx.clip();
      ctx.drawImage(image,(index%4)*width,Math.floor(index/4)*height,
        width,height,-355*.29,-235*.29,width*.29,height*.29);ctx.restore();
    },
    impact(ctx,age,splash) {
      rear(ctx,age,splash);front(ctx,age);
    }
  };
})();
