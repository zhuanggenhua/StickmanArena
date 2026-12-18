// The old arena uses +Y down, +Z away. Convert once for the court and
// invert the same transform for its camera basis and volume ray origin.
function spiritLayout(left,right){
 const engine=DragonSpiritAnimeArena,original=engine.layout,units=98;
 const gap=(right-left)*units,source=engine.timeline(original);
 // Match the original transit time over the shorter free path: subtract
 // the throw offset, orb radius and half target width before scaling.
 const inset=67+87+14;
 const ratio=(gap-inset)/(original.targetX-original.casterX-inset);
 const scene={...original,targetX:original.casterX+gap,
   flight:{speed:176*ratio,launchSpeed:156*ratio,acceleration:630*ratio}};
 const timeline=engine.timeline(scene);
 const sample=t=>engine.sampleFrame(t,scene);
 const worldX=x=>left+(x-scene.casterX)/units;
 // The homing simulation stops at first contact with the hurtbox.
 // The ground release is centred on the victim, not the travelling core.
 const contact=sample(timeline.impactAt);
 const impact=worldX(contact.targetX),growth=2.91;
 const radius=contact.ball.r*growth/units;
 return {scene,units,worldX,sample,impact,timeline,source,growth,radius,left};
}

function makeSpiritField(court,layout){
 const {renderer,camera}=court,T=TournamentThree,root=new T.Group();
 const {scene,units,worldX,sample}=layout;
 root.scale.setScalar(1/units);court.scene.add(root);
 const clock={value:0};
 const sphere=new T.SphereGeometry(1,80,56);
 const noise=` 
 float hash(vec3 p){
   p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);
 }
 float n(vec3 p){
   vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
   vec2 s=vec2(0,1);
   return mix(mix(mix(hash(i),hash(i+s.yxx),f.x),mix(hash(i+s.xyx),hash(i+s.yyx),f.x),f.y),
     mix(mix(hash(i+s.xxy),hash(i+s.yxy),f.x),mix(hash(i+s.xyy),hash(i+1.),f.x),f.y),f.z);
 }
 float cloud(vec3 p){return .57*n(p)+.28*n(2.16*p.yzx+7.4)+.15*n(4.6*p.zxy-4.);}
 float bell(float u){return exp(-u*u);}
 const vec3 ice=vec3(.21,.87,1.),blue=vec3(.035,.34,1.);
`;
 function surface(body,order){
   const mat=new T.ShaderMaterial({
    uniforms:{clock,fade:{value:1}},depthWrite:order===0,transparent:true,
    vertexShader:`varying vec3 m,eye;uniform float clock;
    void main(){m=position;vec3 pos=m;
      vec4 v=modelViewMatrix*vec4(pos,1.);
      eye=normalMatrix*normal;gl_Position=projectionMatrix*v;}`,
    fragmentShader:`varying vec3 m,eye;uniform float clock,fade;
    ${noise}
    void main(){float z=clamp(normalize(eye).z,0.,1.);
      float r=sqrt(max(0.,1.-z*z));
      ${body}}`
   });
   const mesh=new T.Mesh(sphere,mat);mesh.renderOrder=order;root.add(mesh);return mesh;
 }
 const orb=surface(`vec2 uv=m.xy;vec3 L=vec3(0.);
       float phase=clock*2.5;
       float w=cloud(m*3.6+vec3(.34*phase,-phase,.6*phase));
       float grain=cloud(m*8.+vec3(w*2.5,phase,0));
       float edge=r+.042*(w-.5);
       L+=blue*(.11*bell(r/1.5)+.31*bell((edge-1.)/.16));
       {
         float ang=atan(uv.y,uv.x);
         vec2 direction=vec2(cos(ang),sin(ang));
         float streak=cloud(vec3(direction*18.,r*2.-phase*2.));
         float hot=bell(length(uv+vec2(.065*sin(phase),.05*cos(phase)))/(.25+.14*w+.09*streak));
         vec3 shell=mix(vec3(.014,.15,.71),ice,smoothstep(.30,.99,w+.12*z+.15*streak));
         shell+=vec3(1.48,1.12,.91)*hot;
         shell+=vec3(.30,.52,.76)*smoothstep(.49,.78,streak)*bell((r-.42)/.31);
         shell+=vec3(.05,.12,.23)*bell((edge-.83-.06*grain)/.037);
         float f=grain+.23*w;
         shell+=ice*bell((f-.59)/.036)*(.06+.18*r);
         for(int j=0;j<4;j++){
           float k=float(j),u=k*1.84+phase*.54;
           vec3 axis=normalize(vec3(cos(u),sin(u),.72*sin(u*1.36)));
           float b=dot(m,axis)+.22*(w-.5)+.08*(grain-.5)-.36*cos(k+phase);
           shell+=vec3(.86,1.,1.)*bell(b/.018)*smoothstep(.14,.9,r)*(.4+.46*grain);
         }
         float rim=bell((edge-.984)/.018);

         gl_FragColor=vec4(L+mix(shell,vec3(1.1),rim),fade);
       }`,0);
 const halo=surface(`gl_FragColor=vec4(blue,fade*.52*pow(z,3.));`,1);
 halo.material.blending=T.AdditiveBlending;

 function program(gl,vs,fs){
   const pg=gl.createProgram();
   for(const [type,src] of [[gl.VERTEX_SHADER,vs],[gl.FRAGMENT_SHADER,fs]]){
     const shader=gl.createShader(type);
     gl.shaderSource(shader,src);gl.compileShader(shader);
     if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader));
     gl.attachShader(pg,shader);gl.deleteShader(shader);
   }
   gl.linkProgram(pg);
   if(!gl.getProgramParameter(pg,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(pg));
   return pg;
 }
 const gl=renderer.getContext();
 const base=camera.matrix.clone().makeScale(1/units,-1/units,-1/units);
 base.setPosition(worldX(0),scene.ground/units,0);
 const vp=base.clone(),matrix=new Float32Array(16);
 let render;
 function build(){
   render=DragonSpiritAnimeArena.buildFlight(gl,program);
   gl.bindVertexArray(null);renderer.resetState();
 }
 build();
 renderer.domElement.addEventListener('webglcontextrestored',build);
 const burstFx=spiritBurst(T,court.scene,layout.impact,noise);
 // The side view follows the lower arc first, then tracks the core.
 // Offset the projection, never stretch the rendered stage.
 const ease=sealEase;
 let frame,active;
 const axis=new T.Vector3(),anchor=new T.Vector3();
 const sky=court.scene.background.clone(),iceLight=new T.Color(0x56bfff);
 const fill=court.scene.children.find(o=>o.isHemisphereLight);
 function direct(cam,sun){
   const time=frame?.clock||0,a=frame?.impactAge||0;
   const charge=active?ease(.16,1.04,time)*(1-ease(1.72,2.32,time)):0;
   const push=active?ease(1.72,2.32,time)*(1-ease(-.50,.10,a)):0;
   const burst=active?ease(-.50,.10,a)*(1-ease(.72,1.33,a)):0;
   const dim=charge*.64+push*.55+burst*.59;
   sun.intensity=2.56*(1-dim);
   fill.intensity=1.84*(1-.94*dim);
   fill.color.setHex(0xe1f0ff).lerp(iceLight,dim);
   court.scene.background.copy(sky).multiplyScalar(1-.94*dim);
   const zoom=1+1.01*charge+(1.06-.23*(1-ease(2.27,2.66,time)))*push+.77*burst;
   if(zoom===1)return;
   anchor.set(-1.55,1.01,0).multiplyScalar(charge);
   axis.copy(orb.position).multiplyScalar(1/units).add(root.position);
   axis.y-=2.36-2.19*ease(2.26,2.75,time)+1.47*ease(2.85,3.64,time);
   // Keep the lens above the court as the core passes below the tiles.
   if(time>=layout.timeline.groundAt)axis.y=Math.max(1.58,axis.y);
   anchor.addScaledVector(axis,push);
   const framing=1.58-.31*ease(-.04,.25,a)-.62*ease(.64,1.05,a);
   anchor.addScaledVector(axis.set(layout.impact-.81*ease(-.42,.30,a),framing,0),burst);
   anchor.addScaledVector(axis.set(0,1.17,0),1-charge-push-burst);
   anchor.project(cam);
   const shake=burst*(.9*ease(-.02,.04,a)*(1-ease(.05,.37,a))+.68*ease(.53,.61,a)*(1-ease(.68,1.03,a)));
   const x=480*(1+anchor.x)*zoom-480-86*push+8*shake*Math.sin(96*a);
   const y=(200*(1-anchor.y)-104)*zoom-200-12*charge-8*shake*Math.cos(133*a);
   cam.setViewOffset(1920*zoom,800*zoom,x*2,y*2,1920,800);
 }
 const streams=spiritConvergence(T,court.scene);
 function prepare(time,enabled){
   burstFx.visible=enabled;active=enabled;streams.visible=enabled;root.visible=enabled;
   if(!enabled)return;
   frame=sample(time);
   const b=frame.ball;
   clock.value=time;
   // Pass behind the raised hands, then settle into the combat lane by touchdown.
   const a=frame.impactAge;
   burstFx.update(a);
   const gather=ease(.28,1.47,time);
   const settle=ease(-1.23,-.09,a);
   const retreat=1-settle;
   const lane=-(.32+1.70*gather)*retreat;
   const lift=.05*(1-ease(1.56,2.0,time));
   base.setPosition(worldX(0),scene.ground/units+lift,lane*(1-ease(2.3,layout.timeline.groundAt,time)));
   root.position.set(0,lift,lane);

   const fade=time<2?b.glow:1-ease(-.115,.018,a);
   root.visible=fade>.001;
   orb.material.depthWrite=fade>=.995;
   // Keep a rigid sphere. The court depth buffer cuts the visible cap.
   const size=1+(layout.growth-1)*gather;
   const r=b.r*size;
   const {groundAt,impactAt}=layout.timeline;
   const u=Math.min(1,Math.max(0,(time-groundAt)/(impactAt-groundAt-.055)));
   // The last arc crosses the surface at speed, without a hold at the tip.
   const sink=u*u*(2-u);
   const cy=scene.ground-b.y+(r-b.r)-2*r*sink;
   const cx=worldX(b.x)+settle*(layout.impact-worldX(b.x));
   for(const mesh of [orb,halo]){
     mesh.position.set(cx*units,cy,0);
     mesh.scale.setScalar(r*(mesh===orb?1:1.27));
     mesh.material.uniforms.fade.value=mesh===orb?fade:fade*(1-ease(.68,1,sink));
   }
   streams.update(time,a,worldX(b.x),orb.position.y/units+lift,lane,b.ry*size/units);
 }
 function composite(){
   const {x,y,z}=camera.position,e=camera.matrixWorld.elements;
   vp.multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse).multiply(base);
   matrix.set(vp.elements);
   const stage={...frame,matrix,study:true,externalOrb:true,frontZ:-1800,
     eye:[(x-worldX(0))*units,(base.elements[13]-y)*units,(base.elements[14]-z)*units],
     right:[e[0],-e[1],-e[2]],down:[-e[4],e[5],e[6]]};
   renderer.resetState();
   if(frame.impactAge<.31)render(stage);
   gl.bindVertexArray(null);gl.bindTexture(gl.TEXTURE_2D,null);
   renderer.resetState();
 }
 return {prepare,composite,direct};
}

// Tapered light filaments. Each packet has a deterministic birth time,
// direction and radial distance, so seeking and changing views agree.
function spiritConvergence(T,scene){
 const count=97,vertices=new Float32Array(count*18),profile=new Float32Array(count*18);
 const geo=new T.BufferGeometry();
 geo.setAttribute('position',new T.BufferAttribute(vertices,3));
 geo.setAttribute('profile',new T.BufferAttribute(profile,3));
 const mat=new T.ShaderMaterial({side:T.DoubleSide,depthWrite:false,transparent:true,blending:T.AdditiveBlending,
  vertexShader:`attribute vec3 profile;varying vec3 p;
  void main(){p=profile;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
  fragmentShader:`varying vec3 p;
  void main(){
   float line=exp(-p.x*p.x*77.),glow=exp(-p.x*p.x*4.);
   float pulse=sin(3.14159*p.y);
   gl_FragColor=vec4((vec3(.067,.47,1.)*glow+vec3(.88,1.,1.)*line)*pulse,p.z);
  }`});
 const mesh=new T.Mesh(geo,mat);mesh.renderOrder=2;mesh.frustumCulled=false;scene.add(mesh);
 const seed=i=>{const n=4397.15*Math.sin(13.72*i+1.23);return n-Math.floor(n)};
 mesh.update=(t,age,x,y,z,r)=>{
   const charge=sealEase(.14,.8,t)*(1-sealEase(1.6,2.32,t));

   let n=0;
   for(let i=0;i<count;i++){
     const alpha=charge*(.32+seed(i+24));
     if(alpha<.001)continue;
     const u=(seed(i+40)+t*(.65+seed(i)*1.43))%1;
     const angle=i*2.39996,spread=.26+.67*seed(i+62);
     const dx=Math.cos(angle)*spread,dz=Math.sin(angle)*spread,dy=-Math.sqrt(1-spread*spread);
     const width=(.026+.047*seed(i+13));
     const len=(.23+seed(i+11)**3*3.2);
     for(const j of [0,1,2,2,1,3]){
       const k=j>>1,s=(j%2)*2-1;
       const d=r+(1-u)*3.2+(1-k)*len;
       const h=y+d*dy;
       vertices[n]=x+dx*d+s*width;profile[n++]=s;
       vertices[n]=h;profile[n++]=k;
       vertices[n]=z+dz*d;profile[n++]=alpha*Math.sin(u*Math.PI)*sealEase(0,.22,h);
     }
   }
   geo.setDrawRange(0,n/3);geo.attributes.position.needsUpdate=geo.attributes.profile.needsUpdate=true;
 };
 return mesh;
}
