// Split the reviewed composite at its existing optical contributions. Keep the
// legacy WebGL sources pristine. Fail the port if any of the boundaries move.
function cut(text, first, after) {
  const i=text.indexOf(first), j=text.indexOf(after,i+1)
  if(i<0||j<0) throw Error('Arc source drift: '+first+' / '+after)
  return text.slice(i,j)
}
function uniforms(ids) {
  return ids.split(' ').map(id=>'uniform vec4 layer_'+id+';\nuniform vec3 tint_'+id+' = vec3(1.);').join('\n')+'\n'
}
exports.field=function field(code) {
  const old=cut(code,'vec3 eruption(','// A pressure face')
  const head=cut(old,'vec3 eruption(','  float heat')
  const heat=cut(old,'  float heat','  vec2 uv=q')
  const floor=cut(old,'  vec2 uv=q','  // The column breaks')
  const smoke=cut(old,'  // The column breaks','  col+=detonation')
  const jet=old.slice(old.indexOf('  // The sweep collapses'))
  const part=(name,body)=>head.replace('eruption','arc_'+name)+body
  code=code.replace(old,part('contact',heat+'  return col;\n}\n')+
    part('floor','  vec3 col=vec3(0.);\n'+floor+'  return col;\n}\n')+
    part('smoke','  vec3 col=vec3(0.);\n'+smoke+'  return col;\n}\n')+
    part('jet','  vec3 col=vec3(0.);\n'+jet))
  const sweep=cut(code,'  // The tip turns','  return col;')
  code=code.replace(sweep,'').replace('// Ground rupture',
    'vec3 sweepLight(vec2 p,vec2 tip,float t,float f){\n  vec3 col=vec3(0.);\n'+sweep+
    '  return col;\n}\n// Ground rupture')
  const lighting=cut(code,'  if(enabledFx.x>.5){','  if(enabledFx.y>.5){')
  code=code.replace(lighting,`
  if(enabledFx.x>.5){
    f=layer_pool.x;
    vec2 poolP=foot+(p-foot)/layer_pool.z;
    if(layer_pool.y>0.) glow+=layer_pool.y*(gather(poolP,foot,tip,t,f)+gold*bell((f-50.)/3.9)*bell(length(poolP-hand)/34.)*.57);
    f=layer_blade.x;
    vec2 blade=tip-hand;
    vec2 axis=normalize(blade+vec2(.00001,0.));
    vec2 along=hand+axis*dot(p-hand,axis);
    vec2 bladeP=along+(p-along)/layer_blade.z;
    vec2 nearBlade=bladeP-hand-blade*clamp(dot(bladeP-hand,blade)/max(1.,dot(blade,blade)),0.,1.);
    float windup=windowed(f,49.,71.,75.,81.);
    if(layer_blade.y>0.) glow+=layer_blade.y*(
      windup*gold*(.64*bell(length(nearBlade)/58.)+.17*bell(length(nearBlade)/142.))+
      windup*sun*bell(length((p-foot)/vec2(142.,32.)))*.34+
      edgeLight(bladeP,hand,tip,t,f)*(1.-s(79.,82.,f)));
    f=layer_sweep.x;
    vec2 sw=hand+(p-hand)/layer_sweep.z;
    float arc=windowed(f,75.,78.,80.,84.);
    if(layer_sweep.y>0.) glow+=layer_sweep.y*(arc*(white*1.6*star(sw-hand,.24,502.)+gold*bell(length(sw-hand)/114.)*.63)+
      sweepLight(sw,tip,t,f)*(1.-s(79.,82.,f)));
  }
  if(recoilOn&&layer_recoil.y>0.)glow+=recoil(foot+(p-foot)/layer_recoil.z,foot,layer_recoil.x,base)*layer_recoil.y;
  f=layer_beam.x;
  age=layer_beam.w;
`)
  const earth=cut(code,'    if(groundOn&&','  if(enabledFx.z>.5&&age>=0.)')
  const road=earth.replace('    if(groundOn&&f>=77.&&feed>0.){',`
    f=layer_trail.x;
    age=layer_trail.w;
    if(groundOn&&layer_trail.y>0.&&f>=77.&&trailFeed>0.){
      vec3 road=vec3(0.);
      vec2 roadP=vec2(p.x,foot.y+(p.y-foot.y)/layer_trail.z);`)
    .replaceAll('glow+=','road+=').replaceAll('floorPath','trailPath')
    .replaceAll('*feed','*trailFeed').replaceAll('p.y','roadP.y')
    .replace('foot.y+(roadP.y-foot.y)','foot.y+(p.y-foot.y)')
    .replace(/    }\s*}\s*$/,'      glow+=road*layer_trail.y;\n    }\n  }\n')
  if(!road.includes('glow+=road')) throw Error('floor layer missing')
  code=code.replace(earth,road)
    .replace('glow+=strength*visibility*lumen;', 'glow+=layer_beam.y*strength*visibility*lumen;')
    .replace('enabledFx.z>.5?beamVisibility(p-target,age,t):1.',
      'enabledFx.z>.5&&layer_burst.y>0.?beamVisibility((p-target)/layer_burst.z,layer_burst.x,t):1.')
  const blast=cut(code,'  if(enabledFx.z>.5&&age>=0.)','  // Warm luminous')
  code=code.replace(blast,`
  age=layer_contact.x;
  if(enabledFx.z>.5){
    vec2 ground=vec2(target.x,foot.y);
    if(layer_contact.y>0.){
      vec2 impactP=target+(p-target)/layer_contact.z;
      glow+=layer_contact.y*(arc_contact(impactP,t,age,target,foot)+vec3(1.,.91,.69)*bell((age-2.65)/1.34)*2.7);
    }
    float blastAge=layer_burst.x;
    if(layer_burst.y>0.){
      vec2 d=(p-target)/layer_burst.z;
      float ember=windowed(blastAge,4.,13.,33.,67.);
      glow+=layer_burst.y*(detonation(d,t,blastAge)+vec3(1.,.94,.47)*bell((timing.x-timing.z+blastAge-109.)/.74)*2.1+
        copper*ember*bell(length(d/vec2(125.,161.))/1.34)*.34);
    }
    if(layer_floor.y>0.)glow+=layer_floor.y*arc_floor(ground+(p-ground)/layer_floor.z,t,layer_floor.x,target,foot);
    if(layer_smoke.y>0.)glow+=layer_smoke.y*arc_smoke(ground+(p-ground)/layer_smoke.z,t,layer_smoke.x,target,foot);
    if(layer_jet.y>0.)glow+=layer_jet.y*arc_jet(ground+(p-ground)/layer_jet.z,t,layer_jet.x,target,foot);
  }
`).replace('if(f<14.||f>=182.||(!recoilOn','if((!recoilOn')
    .replace('if(enabledFx.z>.5&&age>=0.&&age<15.)','if(layer_contact.y>0.&&enabledFx.z>.5&&age>=0.&&age<15.)')
    .replace('contour*min(1.,tuning.x)','contour*min(1.,tuning.x*layer_contact.y)')
    .replace('border*1.6*tuning.x','border*1.6*tuning.x*layer_contact.y')
  const names='pool blade sweep recoil beam trail contact floor burst jet smoke'
  for(const id of names.split(' ')){
    const contribution=id==='recoil'?'glow+=recoil(':id==='trail'?'glow+=road*':'glow+=layer_'+id+'.y*'
    if(!code.includes(contribution))throw Error('Missing layer contribution: '+id)
    code=code.replace(contribution,contribution.replace('glow+=','glow+=tint_'+id+'*'))
  }
  return uniforms(names)+
    'uniform float trailFeed;\nuniform vec4 trailPath;\n'+code
}

exports.particles=function particles(code){
  const key='float f=timing.x,t=timing.y,age=timing.z;'
  if(!code.includes(key))throw Error('Particle source drift')
  return uniforms('motes stream debris sparks')+'uniform float streamProgress;\n'+code.replace(key,`
  vec4 laneData=layer_motes;
  vec3 tint=tint_motes;
  if(id>=744.&&id<856.) {laneData=layer_stream;tint=tint_stream;}
  if(id>=856.&&id<1140.) {laneData=layer_debris;tint=tint_debris;}
  if(id>=2180.) {laneData=layer_sparks;tint=tint_sparks;}
  float f=laneData.x,t=timing.y,age=timing.z+f-timing.x;
  t+=(f-timing.x)/60.;
  `).replaceAll('timing.w','streamProgress')
  .replace('float perspective=','hue*=tint; w*=laneData.z; len*=laneData.z;\n  v*=laneData.y*step(rnd(id+313.),laneData.w);\n  float perspective=')
}
