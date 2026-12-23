// 130. The initial surge is transient. Sustained emission is registered
// to the alpha of the actual pose sampled by the stage, never a generic flame.
(() => {
  'use strict';
  const duration=4.8,defaultStop=3.8,onset=16/30;
  const smooth=(a,b,t)=>{const u=Math.min(1,Math.max(0,(t-a)/(b-a)));return u*u*(3-2*u);};
  function sample(t,settings){
    const stop=Math.max(0,Math.min(defaultStop,settings.stopAt??Infinity));
    const age=t-onset, activated=stop>onset, release=Math.max(0,t-stop);
    const power=activated?smooth(0,.065,Math.min(t,stop)-onset)*(1-smooth(0,.40,release)):0;
    const flash=power*smooth(0,.125,age-release)*(1-smooth(.19,.41,age));
    const burst=power*(1-smooth(.85,1.24,age));
    const hold=t<stop,brace=stop>.06&&t>0&&t<stop+(activated ? .4 : .07);
    const state=!t?'普通态':hold?(age<0?'压气':age<.35?'发动 · 红白爆发':age<1.25?'外焰与风带展开':'持续 · 红焰贴身')
      :!activated?'取消':release<.68?'解除 · 亮屑消散':'结束';
    const prep=smooth(0,.075,t)*(1-smooth(onset-.035,onset+.028,t))*(1-smooth(0,.07,release));
    return {prep,age,release,power,burst,flash,stop,state,
      casterPose:brace?'tense':'idle',targetPose:'idle',
      casterWash:[1.06,.10,.16,power*.36],characterLight:1+power*.05,targetLight:1,
      ambience:1-.09*power,lightTint:[1,1-.13*burst,1-.09*burst],
      cameraOffset:[flash*Math.sin(t*71)*2.2,flash*Math.cos(t*57)*1.1],depthFloorFar:1200};
  }
  const common=`#version 300 es
    precision highp float;
    uniform mat4 vp;
    uniform vec3 base,right;
    uniform float age,release,power,burst,flash,prep;
    float hash(float k){uint v=uint(k)*1664525u+1013904223u;v=(v^(v>>16u))*2246822519u;return float(v^(v>>13u))/4294967296.;}
    const float tau=6.2831853;
    vec4 project(vec2 p,float depth){
      vec3 toward=vec3(right.z,0.,-right.x);
      return vp*vec4(base+right*p.x+vec3(0.,-p.y,0.)+toward*depth,1.);
    }
  `;
  const materialVS=`
    out vec2 p;
    void main(){
      vec2 corner=vec2(gl_VertexID%2,gl_VertexID/2);
      p=mix(vec2(-248.,-72.),vec2(248.,343.),corner);
      gl_Position=project(p,1.);
    }`;
  const materialFS=`
    uniform sampler2D pose,field;
    in vec2 p;out vec4 color;
    float noise(vec2 q){
      vec2 f=fract(q);
      return texture(field,(floor(q)+.5+f*f*(3.-2.*f))/256.).r;
    }
    float coverage(vec2 xy,float radius){
      vec2 uv=vec2(.5,150.78/151.2)+xy*vec2(1.,-1.)/151.2;
      float lod=log2(radius*float(textureSize(pose,0).x)/151.2);
      return textureLod(pose,uv,max(0.,lod)).a;
    }
    void main(){
      vec2 d=p-vec2(0.,63.);
      float r=length(d);
      if(prep>0.){
        float t=age+16./30.;
        float pulse=0.;
        for(int i=0;i<2;i++){
          float u=(t-.039*float(i))/.17;
          float edge=(r-185.*u)/18.;
          pulse+=exp(-edge*edge)*(1.-smoothstep(.53,1.,u))*smoothstep(0.,.23,u);
        }
        float rim=0.;
        if(abs(p.x)<74. && p.y>0. && p.y<155.)
          rim=(1.-coverage(p,1.))*smoothstep(.03,.39,coverage(p,11.));
        float mist=exp(-dot(d,d)/6300.)*(.43+.48*sin(t*5.8));
        color=prep*(vec4(.29,.47,.62,.44)*pulse+vec4(.97,1.,1.,.81)*rim+vec4(.22,.42,.57,.29)*mist);
        return;
      }
      float flare=exp(-dot(d,d)/(1100.+flash*6900.))*flash;
      vec3 light=vec3(.99,.28,.22)*flare+vec3(.52,.29,.29)*flare*flare;
      float alpha=flare*.68;
      if(burst>.0 && p.y>0.){
        // Short, translucent column at activation. Dissolves from the ground.
        vec2 uv=vec2(.16*p.x,(p.y-482.*age)/31.);
        float n=noise(uv)+.39*noise(2.55*uv+age);
        float threads=noise(vec2(.41*p.x,(p.y-714.*age)/61.));
        float split=noise(vec2(.23*p.x,(p.y-361.*age)/87.)+uv*.17);
        float h=p.y/238.;
        float extent=31.+46.*sin(min(1.,h)*2.64)+25.*(n-.63);
        float pressure=1.-abs(p.x)/extent-.72*h*h+.63*(n-.66)+.25*(threads-.5);
        float mask=smoothstep(-.05,.24,pressure)*(1.-smoothstep(260.,330.,p.y));
        float feed=1.-smoothstep(.93,1.20,age-p.y*.0007);
        float vapor=mask*burst*feed*smoothstep(0.,28.,p.y);
        light+=vec3(.59,.094,.19)*vapor*(.28+.61*n);
        light+=vec3(.82,.31,.43)*vapor*(1.-smoothstep(.08,.23,pressure));
        float shards=smoothstep(.61,.83,split*.61+threads*.39+.19*(n-.61));
        light+=vec3(.83,.31,.46)*vapor*shards;
        alpha+=(.25+.33*shards)*vapor;
      }
      if(abs(p.x)<79. && p.y<174. && p.y> -14.){
        vec2 uv=vec2(p.x/5.,(p.y-125.*age)/11.);
        float a=noise(uv),b=noise(uv*2.26-age*2.);
        float phase=noise(vec2(.067*p.x,(p.y-age*88.)/26.));
        float cells=.57*a+.26*b+.17*phase;
        vec2 flow=vec2((b-.5)*5.,-max(0.,cells-.32)*(18.+15.*phase)+release*74.);
        float solid=coverage(p,.9);
        float nearBody=coverage(p+flow*.42,7.5);
        float broad=coverage(p+flow,16.);
        float halo=coverage(p+flow,27.);
        float tongue=smoothstep(.05,.36,broad+.51*(cells-.58))*smoothstep(.008,.12,broad);
        float rim=smoothstep(.075,.41,nearBody+.11*(cells-.53));
        float outside=1.-solid;
        float energy=power*(1.-smoothstep(137.,171.,p.y));
        float hot=outside*(rim+.63*tongue*smoothstep(.36,.78,cells));
        light+=energy*(vec3(1.,.53,.46)*hot+vec3(.84,.099,.052)*tongue*outside
              +vec3(.25,.018,.029)*halo*outside+vec3(.048,.012,.015)*solid);
        light+=vec3(.50,.35,.29)*energy*hot*smoothstep(.35,.79,b);
        alpha+=energy*(.46*hot+.3*tongue*outside);
      }
      color=vec4(light,min(.95,alpha));
    }`;
  // World-space pressure strips with two emission windows and tapered tails.
  const gatherVS=`
    out float weight,across;
    void main(){
      float i=float(gl_InstanceID);
      float t=age+16./30.;
      bool sweep=i<5.;
      float u=clamp((t-.066-.065*float(!sweep)-hash(i+2.)*.078)/(sweep?.48:.34),0.,1.);
      float s=float(gl_VertexID/2)/128.;
      across=float(gl_VertexID%2)*2.-1.;
      float tip=pow(max(0.,sin(s*3.14159)),1.45);
      float a=sweep?i*2.4+(s-.5)*2.95+u*4.3:(s-.5)*1.92+1.57+(u-.36)*3.85;
      float thickness=tip*(sweep?8.:17.)*(1.-.64*u);
      float radius=(sweep?56.+202.*u:132.-92.*u)+across*thickness;
      vec3 q=vec3(cos(a)*radius,sin(a)*radius,0.);
      float tilt=sweep?.145:.21+.19*hash(i);
      q.yz=q.y*vec2(sin(tilt),cos(tilt));
      float rot=sweep?0.:(i==5.?.76:i==6.?-.68:i==7.?2.95:1.53);
      q.xy=mat2(cos(rot),sin(rot),-sin(rot),cos(rot))*q.xy;
      if(!sweep){
        q.xy+=vec2(13.*cos(i*4.),12.*sin(i*4.));
        q.y+=across*thickness*.47;
      }
      q.y+=sweep?46.-35.*u+i*5.+across*thickness*.73:69.;
      gl_Position=project(q.xy,q.z*.31);
      weight=prep*smoothstep(0.,.24,u)*(1.-smoothstep(.66,1.,u))*smoothstep(0.,.1,tip);
    }`;
  const gatherFS=`
    in float weight,across;out vec4 color;
    void main(){color=vec4(.56,.95,1.,.79)*weight*(1.-smoothstep(.67,1.,abs(across)));}`;
  const bandVS=`
    out float weight,across;uniform bool arena;
    void main(){
      float i=float(gl_InstanceID/2),strand=float(gl_InstanceID%2);
      float wave=step(4.,i),id=mod(i,4.);
      float birth=.012+.037*id+wave*.51;
      float u=clamp((age-birth)/(.59+.024*id),0.,1.);
      float s=float(gl_VertexID/2)/128.,side=float(gl_VertexID%2)*2.-1.;
      float angle=(s-.5)*(2.88+.39*id)+id*4.03+u*5.74+wave*1.83;
      float radius=(72.+305.*pow(u,.67))*(.82+.065*id)+flash*85.;
      float tip=pow(max(0.,sin(s*3.141593)),1.36);
      float thick=tip*(4.+(7.+wave*4.)*sin(3.141593*u)+22.*flash);
      float lift=40.+id*34.+u*(38.+id*6.)-wave*14.+radius*cos(angle)*(.042-id*.023)+radius*sin(angle)*.102;
      float flank=thick*(strand*(.85+s)+side*(1.-.83*strand));
      across=side;
      radius+=flank*1.10;
      lift+=flank*.63+14.*(s-.5);
      vec3 world=base+vec3(radius*cos(angle),-lift,radius*sin(angle));
      if(arena){
        // Reduce the angle to the stage camera. Preserve depth for occlusion.
        world.z=base.z+(world.z-base.z)*.35;
        world.xy+=(base.xy-vec2(480.,200.))*(world.z-base.z)/660.;
      }
      gl_Position=vp*vec4(world,1.);
      weight=step(birth,age-release)*smoothstep(0.,.12,u)*(1.-smoothstep(.63,1.,u))*smoothstep(0.,.07,tip)*power;
    }`;
  const bandFS=`
    in float weight,across;out vec4 color;
    void main(){float aa=clamp(fwidth(across),.04,1.);
      color=vec4(.99,.699,.75,.79)*weight*(1.-smoothstep(1.-aa,1.,abs(across)));}`;
  const particleVS=`
    out vec2 uv;out float brightness,hot;
    void main(){
      float i=float(gl_InstanceID)*9.;hot=gl_InstanceID<120?1.:hash(i+7.);
      float a=hash(i)*tau;
      uv=vec2(gl_VertexID%2,gl_VertexID/2)*2.-1.;
      vec2 dir=vec2(cos(a),sin(a)),p;float reach,width,z;
      if(prep>0.){
        float u=fract((age+.534)*1.93+hash(i+1.));
        p=vec2(0.,64.)+dir*(37.+u*(44.+hash(i+2.)*87.));
        z=sin(i)*47.;width=1.2+hash(i+3.);reach=width*(1.+hash(i+4.));
        brightness=prep*sin(u*3.14159);hot=-1.;
      }else if(gl_InstanceID<32){
        float u=clamp((age-.058*hash(i+1.))/.234,0.,1.);
        p=vec2(0.,64.)+dir*(18.+u*295.);
        reach=(27.+114.*hash(i+2.))*sin(3.14159*u);width=1.+2.*hash(i+3.);
        brightness=power*(1.-smoothstep(.33,1.,u));z=3.;
      }else if(gl_InstanceID<120){
        float u=clamp((age-.23*hash(i+1.))/(.52+.6*hash(i+2.)),0.,1.);
        p=vec2(0.,64.)+dir*(31.+u*(89.+211.*hash(i+3.)));
        p.y+=u*60.;z=sin(i)*54.;
        reach=width=(1.1+4.*hash(i+4.));brightness=power*sin(3.14159*u)*step(.23*hash(i+1.),age-release);
      }else{
        float life=.22+.37*hash(i+1.);
        float u=fract(age/life+hash(i+2.));
        p=vec2((hash(i+3.)-.5)*88.,hash(i+4.)*98.)+vec2(dir.x*17.,53.)*u;
        dir=normalize(vec2(dir.x*.33,1.));z=sin(i)*32.;
        reach=.78+2.7*hash(i+5.);width=1.12;
        brightness=sin(u*3.14159)*smoothstep(0.,.32,age)
          *(1.-smoothstep(.0,.61,release))*step(release,u*life);
      }
      vec2 q=p+dir*(reach*uv.y)+vec2(-dir.y,dir.x)*uv.x*width;
      gl_Position=project(q,z);
    }`;
  const particleFS=`
    in vec2 uv;in float brightness,hot;out vec4 color;
    void main(){color=(hot<0.?vec4(.86,1.2,1.5,.5):mix(vec4(1.33,.17,.08,.31),vec4(1.8,1.17,1.03,.45),hot))*max(0.,brightness)*(1.-smoothstep(.03,.97,length(uv)));}
  `;
  const exposureVS=`
    out vec2 screen;
    void main(){
      screen=vec2(gl_VertexID%2,gl_VertexID/2)*2.-1.;
      gl_Position=vec4(screen,0.,1.);
    }`;
  const exposureFS=`
    in vec2 screen;out vec4 color;
    void main(){
      vec4 pivot=project(vec2(0.,66.),0.);
      vec2 d=screen-pivot.xy/pivot.w;
      float energy=flash*(.27+.35*exp(-dot(d,d)*.94));
      color=vec4(1.,.26,.215,.61)*energy;
    }`;
  function create(gl,compile,settings){
    const vao=gl.createVertexArray(),poses=new WeakMap();
    function make(v,f){
      const program=compile(gl,common+v,common+f);
      const names=['vp','base','right','age','power','burst','flash','release','prep','pose','field','arena'];
      const loc=Object.fromEntries(names.map(k=>[k,gl.getUniformLocation(program,k)]));
      return (s,stage)=>{
        gl.useProgram(program);
        gl.uniformMatrix4fv(loc.vp,false,stage.matrix);gl.uniform3fv(loc.right,stage.right??[1,0,0]);
        gl.uniform3f(loc.base,settings.casterX,settings.ground,5);
        for(const k of ['age','power','burst','flash','release','prep'])gl.uniform1f(loc[k],s[k]);
        gl.uniform1i(loc.arena,!stage.study);gl.uniform1i(loc.pose,0);gl.uniform1i(loc.field,1);
      };
    }
    const gather=make(gatherVS,gatherFS);
    const exposure=make(exposureVS,exposureFS);
    const gas=make(materialVS,materialFS),rings=make(bandVS,bandFS),particles=make(particleVS,particleFS);
    const field=gl.createTexture(),data=new Uint8Array(65536);
    let seed=130;
    for(let i=0;i<data.length;i++){seed=(Math.imul(1664525,seed)+1013904223)>>>0;data[i]=seed>>>24;}
    gl.bindTexture(gl.TEXTURE_2D,field);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.R8,256,256,0,gl.RED,gl.UNSIGNED_BYTE,data);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    function mask(art){
      gl.activeTexture(gl.TEXTURE0);
      if(!poses.has(art)){
        const tex=gl.createTexture();poses.set(art,tex);gl.bindTexture(gl.TEXTURE_2D,tex);
        gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,art);
        gl.generateMipmap(gl.TEXTURE_2D);
        for(const wrap of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,wrap,gl.CLAMP_TO_EDGE);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
      }else gl.bindTexture(gl.TEXTURE_2D,poses.get(art));
      gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,field);
    }
    return (t,stage)=>{
      const s=sample(t,settings);
      if(!s.prep&&(s.age<=0||s.stop<=onset||s.release>.64))return;
      gl.bindVertexArray(vao);gl.enable(gl.BLEND);gl.disable(gl.CULL_FACE);
      gl.enable(gl.DEPTH_TEST);gl.depthMask(false);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      mask(stage.scene.fighterFrame('caster',s.casterPose,t));
      gas(s,stage);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
      if(s.prep){gather(s,stage);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,258,9);}
      else if(s.age<1.5&&s.power>0){rings(s,stage);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,258,16);}
      gl.blendFuncSeparate(gl.ONE,gl.ONE,gl.ZERO,gl.ONE);
      particles(s,stage);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,s.prep?86:167);
      if(s.flash>0){
        gl.disable(gl.DEPTH_TEST);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
        exposure(s,stage);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);gl.enable(gl.DEPTH_TEST);
      }
      gl.activeTexture(gl.TEXTURE0);gl.depthMask(true);
    };
  }
  window.AnimeTrioEffects??={};
  window.AnimeTrioEffects.kaioken={title:'界王拳',duration,normalCaster:true,sample,create,
    phases:[{time:0,label:'普通态'},{time:.1,label:'起压'},{time:8/30,label:'蓄力'},{time:.5,label:'收束'},{time:.6,label:'爆发'},{time:1,label:'外焰'},
      {time:1.4,label:'二次风压'},{time:2.3,label:'贴身状态'},{time:3.95,label:'解除'},{time:4.8,label:'结束'}]};
})();
