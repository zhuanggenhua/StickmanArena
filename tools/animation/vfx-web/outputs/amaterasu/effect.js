/* Three-dimensional black flame volumes, crimson flow and world-space residue. */
(() => {
  'use strict';
  const smooth=(a,b,t)=>{const u=Math.max(0,Math.min(1,(t-a)/(b-a)));return u*u*(3-2*u);};
  const noise=`
    float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+1.),f.x),f.y),f.z);}
    float fbm(vec3 p){return noise3(p)*.56+noise3(p*2.03)*.28+noise3(p*4.13)*.16;}
  `;
  function stageState(t,scene,sample){
    const s=sample(t),shake=s.flash;
    return {clock:t,scene,casterPose:'idle',targetPose:s.power>.2?'hurt':'idle',targetX:s.target.x,
      targetLight:1-s.power*.12+s.flash*.5,characterLight:1+s.flash*.24,
      lightTint:[1+s.flash*.12,1+s.flash*.06,1+s.flash*.10],ambience:1+s.flash*.35,
      cameraOffset:[Math.sin(s.age*71)*2.5*shake,Math.sin(s.age*89)*2*shake],depthFloorFar:1200};
  }
  function build(gl,program,sample,targetAt){
    // A periodic grayscale flow field. Build once in full JS precision, then
    // filter on the GPU; this avoids fine hash artifacts on interpolated lofts.
    const pixels=new Uint8Array(256*256),fade=x=>x*x*(3-2*x),lerp=(a,b,t)=>a+(b-a)*t;
    function field(x,y,nx,ny){
      const ix=Math.floor(x),iy=Math.floor(y),fx=fade(x-ix),fy=fade(y-iy);
      const hash=(a,b)=>{const s=Math.sin(((a%nx)+nx)%nx*127.1+((b%ny)+ny)%ny*311.7+19.2)*43758.5453;return s-Math.floor(s);};
      return lerp(lerp(hash(ix,iy),hash(ix+1,iy),fx),lerp(hash(ix,iy+1),hash(ix+1,iy+1),fx),fy);
    }
    for(let y=0;y<256;y++)for(let x=0;x<256;x++){
      let value=0;for(let oct=0;oct<4;oct++){const nx=4*2**oct,ny=2*2**oct;value+=field(x/256*nx,y/256*ny,nx,ny)*[.56,.26,.12,.06][oct];}
      pixels[y*256+x]=Math.round(value*255);
    }
    const flow=gl.createTexture();gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D,flow);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.R8,256,256,0,gl.RED,gl.UNSIGNED_BYTE,pixels);
    for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,axis,gl.REPEAT);
    for(const filter of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,filter,gl.LINEAR);
    const volume=program(gl,`#version 300 es
      precision highp float;uniform mat4 vp;uniform vec3 body,ground;uniform sampler2D flow;uniform float clock,age,power,residue,exit;
      out vec3 world,N,local;out vec2 uv;flat out float seed,groundFire,lifeWeight;${noise}
      vec3 path(float h,float height,float a,float s){
        float sway=sin(h*7.-age*5.+s*13.)*sin(h*3.14159);
        float curl=sin(h*5.-age*4.+s*17.);
        return vec3(sway*height*.035+h*h*cos(a)*height*.07,-h*height,
          curl*sin(h*3.14159)*height*.03+h*h*sin(a)*height*.045);
      }
      void main(){
        const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        float id=float(gl_InstanceID);seed=fract(sin(id*127.1+9.)*43758.5453);groundFire=step(35.,id);
        int segment=gl_VertexID/6,level=segment/12;vec2 corner=q[gl_VertexID%6];
        float h=(float(level)+corner.y)/28.,angle=(float(segment%12)+corner.x)/12.*6.2831853;
        float a=id*2.399963,rootRadius=(id<8.?12.+seed*15.:15.+seed*45.);
        float height=id<8.?390.+seed*110.:80.+seed*120.;
        float span=.60+seed*.54,life=fract(max(0.,age)/span+seed);
        lifeWeight=smoothstep(0.,.12,life)*(1.-smoothstep(.68,1.,life));
        height*=id<8.?.50+.50*sin(life*3.14159):.55+.65*sin(life*3.14159);
        height*=1.+.18*exp(-pow((age-.22)/.13,2.));
        float strength=mix(power,residue,groundFire);
        if(groundFire>.5){height=25.+seed*60.;rootRadius=25.+seed*80.;lifeWeight=1.;}
        height*=smoothstep(0.,.14,age);
        vec3 origin=mix(body,ground,groundFire)+vec3(cos(a)*rootRadius,0,sin(a)*rootRadius*.75);
        if(id<8.)origin.y-=life*60.*smoothstep(0.,.18,age);
        if(id>=8.&&groundFire<.5)origin+=vec3(cos(a)*life*22.,-life*(210.+seed*210.)*smoothstep(0.,.18,age),sin(a)*life*18.);
        vec3 center=path(h,height,a,seed),tangent=normalize(path(h+.005,height,a,seed)-path(h-.005,height,a,seed));
        vec3 right=normalize(cross(tangent,vec3(cos(a),0,sin(a)))),front=cross(right,tangent);
        float radius=(id<8.?44.+seed*26.:24.+seed*30.)*pow(max(0.,sin(h*3.14159)),.44)*(1.-h*.38);
        float lobe=texture(flow,vec2(angle/6.2831853+seed,h*.85-age*.85+seed)).r;
        radius*=(.65+.35*sqrt(max(0.,strength)))*(.55+lobe*.95);
        if(id<8.)radius*=pow(max(.001,sin(life*3.14159)),.55);
        if(id>=8.&&groundFire<.5)radius*=sin(life*3.14159);
        if(groundFire>.5)radius*=.7;
        local=center+right*cos(angle)*radius+front*sin(angle)*radius*.72;
        world=origin+local;N=normalize(right*cos(angle)+front*sin(angle)/.72);uv=vec2(angle/6.2831853,h);
        gl_Position=vp*vec4(world,1.);
      }`, `#version 300 es
      precision highp float;uniform vec3 eye;uniform sampler2D flow;uniform float clock,age,power,residue,exit,flash;
      in vec3 world,N,local;in vec2 uv;flat in float seed,groundFire,lifeWeight;out vec4 O;${noise}
      void main(){
        float strength=mix(power,residue,groundFire);if(strength<.002||world.y>318.5)discard;
        float direction=texture(flow,vec2(uv.x*2.+seed,uv.y-age*1.3+seed)).r;
        float wave=texture(flow,vec2(uv.x*2.5+seed*.7,uv.y*3.5-age*1.8+seed)).r;
        float erosion=groundFire>.5?1.-residue:exit;
        float mask=smoothstep(erosion*.94-.12,erosion*.94+.08,uv.y);
        float threshold=mix(.26,.46,smoothstep(.18,.92,uv.y))+.12*erosion;
        float aa=max(.01,fwidth(wave));
        float coverage=smoothstep(threshold-aa,threshold+aa,wave);
        float opacity=strength*mask*coverage*lifeWeight;if(opacity<.015)discard;
        float rim=pow(1.-abs(dot(normalize(N),normalize(eye-world))),3.);
        float red=smoothstep(.32,.60,direction)*smoothstep(.33,.62,wave);
        vec3 color=mix(vec3(.003,.001,.003),vec3(.38,.002,.009),red);
        color+=vec3(.22,.003,.012)*rim*.25+vec3(1.4,.05,.12)*rim*flash;
        color+=vec3(5.5,2.5,3.0)*flash*smoothstep(.48,.7,direction)*(1.-smoothstep(.25,.65,uv.y));
        O=vec4(color*opacity,opacity);
      }`);
    const puddle=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 body,ground;out vec2 uv;out vec3 world;flat out float bodyMark;
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];bodyMark=float(gl_InstanceID);float radius=mix(155.,78.,bodyMark);
        world=mix(ground,body,bodyMark)+vec3(uv.x*radius,-1.0,uv.y*radius*.62);gl_Position=vp*vec4(world,1.);}`,
      `#version 300 es
      precision highp float;uniform sampler2D flow;uniform float clock,age,power,residue,flash;in vec2 uv;in vec3 world;flat in float bodyMark;out vec4 O;
      void main(){float field=texture(flow,uv*1.1+vec2(clock*.035,0)).r,angle=atan(uv.y,uv.x);
        float torn=.12*sin(angle*7.+field*4.)+.12*sin(angle*13.);
        float edge=length(uv)+.33*(field-.5)+torn;
        float opacity=(1.-smoothstep(.43,.94,edge))*mix(residue,power*.78,bodyMark)*.90;
        if(opacity<.003)discard;float grain=smoothstep(.56,.75,field);
        vec3 color=vec3(.003,.001,.002)+vec3(.15,.002,.008)*grain;
        color+=vec3(.8,.03,.07)*flash*pow(1.-min(1.,length(uv)),3.);
        O=vec4(color*opacity,opacity);
      }`);
    const wisps=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float clock,age,power,exit;uniform vec3 origins[28];
      out vec2 uv;out float opacity;flat out float seed;${noise}
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];int id=gl_InstanceID;seed=fract(sin(float(id)*127.1+2.)*43758.5453);
        float life=mod(max(0.,age)+seed*1.15,1.15),a=float(id)*2.399963;
        vec3 center=origins[id]+vec3(cos(a)*(20.+seed*52.)*life,-(110.+seed*130.)*life,sin(a)*(18.+seed*33.)*life);
        center.y-=35.+seed*100.;
        vec3 f=normalize(eye-center),right=normalize(cross(vec3(0,1,0),f)),up=cross(f,right);
        float size=(2.6+seed*4.5)*sin(3.14159*life/1.15);
        opacity=smoothstep(0.,.08,life)*(1.-smoothstep(.75,1.15,life))*smoothstep(0.,.10,age)*(1.-smoothstep(.35,1.,exit));
        gl_Position=vp*vec4(center+right*uv.x*size+up*uv.y*size*1.6,1.);
      }`, `#version 300 es
      precision highp float;in vec2 uv;in float opacity;flat in float seed;out vec4 O;
      void main(){float x=uv.x+sin(uv.y*3.+seed*7.)*.3;
        float shape=1.-smoothstep(.13,.66,abs(x)+pow(abs(uv.y),2.)*.52);float alpha=shape*opacity;
        if(alpha<.01)discard;O=vec4(vec3(.012,.001,.005)*alpha,alpha);}`);
    const slash=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 body;uniform float age;out vec2 uv;out float alpha;
      void main(){const vec2 q[6]=vec2[6](vec2(0,-1),vec2(1,-1),vec2(1,1),vec2(0,-1),vec2(1,1),vec2(0,1));
        int segment=gl_VertexID/6;float id=float(gl_InstanceID),seed=fract(sin(id*127.1)*43758.5453);
        uv=q[gl_VertexID%6];float u=(float(segment)+uv.x)/20.;float a=id*2.399963+u*(1.0+seed*1.4)+age*.8;
        float r=(24.+age*110.)*(1.-u*.30),y=-u*(110.+seed*180.);
        vec3 center=body+vec3(cos(a)*r,y,sin(a)*r);
        float width=(1.-u)*sin(u*3.14159)*(9.+seed*12.);
        alpha=smoothstep(0.,.07,age)*(1.-smoothstep(.24,.7,age));
        gl_Position=vp*vec4(center+vec3(0,uv.y*width,0),1.);}`,
      `#version 300 es
      precision highp float;in vec2 uv;in float alpha;out vec4 O;
      void main(){float mask=(1.-smoothstep(.65,1.,abs(uv.y)))*alpha;
        O=vec4(vec3(.008,.001,.003)*mask,mask);}`);
    const blank=gl.createVertexArray(),programs=[volume,puddle,wisps,slash];
    const names=['vp','body','ground','eye','clock','age','power','residue','exit','flash','origins','flow'];
    const uniforms=new Map(programs.map(pg=>[pg,Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(pg,n)]))]));
    function use(pg,stage,s){const u=uniforms.get(pg);gl.useProgram(pg);gl.uniformMatrix4fv(u.vp,false,stage.matrix);
      for(const [name,value] of [['body',s.body],['ground',s.ground],['eye',stage.eye]])gl.uniform3fv(u[name],value);
      for(const name of ['age','power','residue','exit','flash'])gl.uniform1f(u[name],s[name]);gl.uniform1f(u.clock,s.time);
      gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_2D,flow);gl.uniform1i(u.flow,3);return u;}
    return (_time,stage)=>{
      const s=sample(stage.clock);if(!s.active)return;
      gl.enable(gl.DEPTH_TEST);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.bindVertexArray(blank);gl.disable(gl.CULL_FACE);gl.depthMask(false);
      use(puddle,stage,s);gl.drawArraysInstanced(gl.TRIANGLES,0,6,2);
      // Cutout/transparent tongues test against the opaque scene without writing
      // depth: a faint front fragment must not reject the flame layers behind it.
      gl.enable(gl.CULL_FACE);gl.frontFace(gl.CW);gl.cullFace(gl.BACK);
      use(volume,stage,s);gl.drawArraysInstanced(gl.TRIANGLES,0,28*12*6,48);
      gl.disable(gl.CULL_FACE);gl.frontFace(gl.CCW);
      gl.depthMask(false);use(slash,stage,s);gl.drawArraysInstanced(gl.TRIANGLES,0,20*6,7);
      const u=use(wisps,stage,s),origins=[];
      for(let i=0;i<28;i++){
        const n=Math.sin(i*127.1+2.)*43758.5453,seed=n-Math.floor(n),life=(Math.max(0,s.age)+seed*1.15)%1.15;
        const at=targetAt(s.time-life);origins.push(at.x,at.ground,at.z);
      }
      gl.uniform3fv(u.origins,new Float32Array(origins));gl.drawArraysInstanced(gl.TRIANGLES,0,6,28);gl.depthMask(true);
    };
  }
  async function create(mode,scene,controller){
    const canvas=document.createElement('canvas');canvas.width=960;canvas.height=mode==='study'?540:400;
    const sample=t=>controller.cast.sample(t),stageSample=(t,scene)=>stageState(t,scene,sample);
    const factory=(gl,p)=>mode==='study'?createAmaterasuStudyStage(gl,p,stageSample):createDragonArenaStage(gl,p,stageSample,null);
    const renderer=DragonBeamVolume.createStudy(canvas,factory,(gl,p)=>build(gl,p,sample,t=>controller.track.at(t)),true);
    renderer.draw(.96,{x:scene.casterX,y:scene.ground},{scene,camera:'reference',sceneKey:'warm'});
    return {draw(ctx,time,camera='reference'){
      const revision=controller.track.revision+'/'+controller.cast.revision;
      const frame=renderer.draw(time,{x:scene.casterX,y:scene.ground},{scene,camera,sceneKey:revision});ctx.drawImage(frame,0,0);
    }};
  }
  window.AmaterasuEffect={create};
})();
