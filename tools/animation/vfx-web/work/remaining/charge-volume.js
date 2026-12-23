// 003. World units are pixels at the fighter's plane. +Y up, +Z toward camera.
(()=>{
  const params=new URLSearchParams(location.search);
  if(params.get('chargeStyle')!=='volume')return;
  const fx=window.chargeFX;
  const study=params.has('study');
  Object.assign(fx,{zero:true,volume:true,study,yaw:32,renderer:'WebGL 2 · 连续边缘材质 / 空间风带 / 脚下粒子'});
  const header=`#version 300 es
    precision highp float;precision highp int;
    uniform float age,cut,focus;
    uniform vec3 right,up,eye;
    uniform vec2 pivot;
    uniform bool study;
    uniform sampler2D field;
    uniform int layer;
    float rand(float k){return fract(sin(k*37.14+5.)*4127.37);}
    float noise(vec2 p){
      vec2 f=fract(p);
      return textureLod(field,(floor(p)+f*f*(3.-2.*f)+.5)/256.,0.).r-.5;
    }
    vec4 project(vec3 p){
      vec3 q=p-vec3(0.,study?114.:0.,0.);
      float w=study?1.-dot(q,eye)/610.:1.;
      vec2 screen=vec2(dot(q,right),dot(q,up))*focus+pivot*w;
      return vec4(screen/vec2(480.,200.),-dot(q,eye)/1100.,w);
    }
    const float pi=3.14159265;
    float openTime(){return smoothstep(.08,.21,age);}
  `;
  const surfaceVS=`
    out vec3 point,normal;
    out vec2 uv;
    out float weight;
    void main(){
      int k=gl_VertexID/2;
      float s=float(k)/160.,b=float(gl_VertexID%2);
      float id=float(gl_InstanceID),t=age;
      float off=max(0.,age-cut),u=openTime();
      vec3 p;
      normal=vec3(0.);
      weight=1.;uv=vec2(s,b);
      if(layer==0){
        float v=(id+b)/80.;
        float a=s*2.*pi;
        vec2 dir=vec2(cos(a),sin(a));
        float l=(v-.5)*pi;
        float y=sin(l),h=cos(l);
        // The mesh is a carrier. Its silhouette lies beyond the visible rim.
        float r=(.62+.38*u)*(1.-.55*smoothstep(.0,.19,off));
        normal=vec3(dir.x*h,y,dir.y*h);
        p=normal*vec3(106.,134.,104.)*r;
        p.y+=69.+off*94.;
        weight=u;
      }else if(layer==1){
        // Launch staggered crescent sheets from the lower flanks.
        float side=mod(id,2.)*2.-1.;
        float life=clamp((t-.027*floor(id*.5))/.57,0.,1.);
        float v=s*(.92+.16*rand(id+43.))+.98*life*life;
        float phi=side*((v-.62)*4.05+.65*life)+1.57+floor(id*.5)*2.46;
        phi+=.26*sin(id*4.+v*4.6+life)+.26*id;
        phi+=side*max(0.,v-.54)*2.74;
        float r=34.+sin(v*2.7)*27.+6.*sin(6.*v+id);
        float w=(b-.5)*pow(max(0.,sin(pi*s)),1.08)*(id<2.?17.:10.);
        float split=noise(vec2(v*12.-t*6.,id));
        w*=1.+.99*split;
        p=vec3(cos(phi)*r,v*(213.+rand(id+2.)*42.)-28.+w*.58,sin(phi)*r);
        p+=right*w;
        weight=smoothstep(0.,.19,life)*(1.-smoothstep(.64,1.,life));
      }else if(layer==2){
        // Detached pressure shreds peel outwards in a tilted plane.
        float life=clamp((t-.054-.139*floor(id/4.))/.52,0.,1.);
        float a=2.5*id+life*3.8+s*(1.14+rand(id+22.)*1.52);
        float r=72.+life*198.;
        float w=(b-.5)*pow(max(0.,sin(s*pi)),1.18)*(3.+27.*rand(id));
        float phase=id*.75;
        float slope=mix(.55,.19,smoothstep(2.,12.,id));
        p=vec3(cos(a)*r,63.+rand(id+32.)*38.+w+sin(a+phase)*slope*r,sin(a)*r);
        p+=right*w*.53;
        weight=sin(pi*life)*.71;
      }else{
        float a=id*2.39996;
        float h=sin(s*pi*.5);
        float r=h*(81.+95.*rand(id));
        float w=(b-.5)*(1.-s)*(6.+rand(id+8.)*54.);
        p=vec3(cos(a)*r,388.*s,sin(a)*r)+right*w;
        weight=1.-smoothstep(.035,.112,t);
      }
      point=p;gl_Position=project(p-right*3.35);
    }`;
  const sparkVS=`
    out vec3 point,normal;
    out vec2 uv;
    out float weight;
    void main(){
      float i=float(gl_InstanceID);
      float s=float(gl_VertexID/2)/8.,b=float(gl_VertexID%2);
      float a=i*2.39996;
      vec3 dir=vec3(cos(a),0.,sin(a));
      float life=fract(age*(3.+rand(i))+rand(i+9.));
      float amp=sin(life*pi);
      vec3 p;
      uv=vec2(s,b);normal=vec3(0.);
      float w=(b-.5)*(1.-s);
      float len=(16.+rand(i+11.)*30.)*(.82+.23*amp);
      p=dir*(s*len+8.)+vec3(0.,-22.+s*s*rand(i+1.)*12.,0.);
      // Short ground-facing sparks retain their spread from the low arena camera.
      p+=up*w*9.;
      if(!study)p.y-=p.z*.44+3.;
      weight=(.6+.4*amp)*smoothstep(.0,.12,age);
      point=p;gl_Position=project(p-right*3.35);
    }`;
  const surfaceFS=`
    in vec3 point,normal;
    in vec2 uv;
    in float weight;
    uniform bool front;
    out vec4 outColor;
    void main(){
      if((dot(point,eye)>0.)!=front||weight<.001)discard;
      float off=max(0.,age-cut);
      float a=weight;
      vec3 tint=vec3(.96,1.,1.);
      if(layer==0){
        // Tangent-space rim: sample a vertically advected, correlated field.
        // A wide low-frequency crest drives both edges; fine detail only erodes the tips.
        vec3 n=normalize(normal);
        // Closest approach of the view ray in ellipsoid space. Both surfaces
        // sample the same column even with a perspective camera.
        vec3 radii=vec3(106.,134.,104.);
        vec3 sight=normalize((study?eye*610.+vec3(0.,114.,0.)-point+right*3.35:eye)/radii);
        vec3 column=n-sight*dot(n,sight);
        vec3 basis=normalize(cross(up,sight));
        vec2 q=vec2(dot(column,basis),dot(column,cross(sight,basis)));
        float r=length(q);
        vec2 dir=q/max(.001,r);
        float top=smoothstep(-.34,.94,dir.y);
        float t=age*1.32;
        vec2 flow=vec2(q.x*3.45,q.y*3.4-t*5.7);
        float drift=noise(flow*.71+vec2(t*.7,0.));
        flow.x+=.29*drift;
        float wave=noise(flow)+.39*noise(flow*2.18);
        float plume=noise(vec2(flow.x*2.15,flow.y*.73)+drift*.34);
        float grit=noise(flow*vec2(7.,1.7))+.44*noise(flow*vec2(12.,3.9));
        float crest=pow(max(0.,plume+.49),2.);
        float lateral=noise(vec2(flow.y*1.47,flow.x*.56));
        float broad=(.099*wave+.062*drift+.053*lateral)*(.58+.42*top);
        float mid=.687-.098*dir.y*(1.-dir.y*dir.y)-.045*dir.y*dir.y+.82*broad;
        float bunched=noise(vec2(dir.x*6.+dir.y*3.,dir.y*4.-age*6.));
        float tongue=pow(max(0.,bunched+.54),3.);
        float jet=noise(vec2(flow.x*4.7+dir.y*4.,flow.y*.51));
        float sweep=noise(dir*24.+vec2(t*2.,r*6.-t*8.));
        float trail=(.066*jet+.12*grit)*(.28+.72*top);
        float width=.044+.048*top+.021*wave;
        float ragged=.035*plume+.106*top*crest+.12*tongue*top+trail+.042*sweep;
        mid+=.053*top*max(0.,bunched);
        float outward=mid+width+ragged;
        float inward=mid-width+.44*ragged-.039*sweep;
        float edge=min(outward-r,r-inward);
        float hot=smoothstep(-.032,.024,edge);
        float soft=smoothstep(-.082,.011,edge);
        float body=1.-smoothstep(inward-.12,outward,r);
        float sheet=front?.38:1.;
        a*=min(1.,(hot*.82+soft*.21)*sheet+body*(front?.038:.46));
        tint=mix(vec3(.48,.56,.62),vec3(.979,1.,1.),soft);
      }else if(layer==1){
        tint=vec3(.87,1.,.98);
        a*=1.-.32*smoothstep(.25,.51,abs(uv.y-.5));
        a*=smoothstep(.04,.12,age);
        float torn=noise(vec2(uv.x*12.-age*6.,uv.y*1.3+age*4.));
        float strand=noise(vec2(uv.x*3.,uv.y*11.));
        a*=smoothstep(-.37,-.18,torn+.23*strand+.28-abs(uv.y-.5));
        a*=smoothstep(.03,.32,uv.x);
      }else if(layer==2){
        a*=smoothstep(-.33,-.14,noise(uv*vec2(15.,2.)+vec2(age*3.,0.))+.18-abs(uv.y-.5)*.45);
      }
      float n=noise(point.xy/vec2(17.,29.)+point.z*.037);
      a*=1.-smoothstep(.005,.16,off+.15*n*step(.001,off));
      if(layer!=5)a*=smoothstep(-48.,-31.,point.y);
      outColor=vec4(tint*a,a);
    }`;
  const actorVS=`
    uniform vec3 actor;
    out vec2 uv;
    void main(){
      uv=vec2(gl_VertexID%2,gl_VertexID/2);
      vec3 p=vec3(actor.x,0.,0.)+right*(uv.x-.5)*155.*actor.y+up*(367./384.-uv.y)*155.;
      gl_Position=project(p);
    }`;
  const actorFS=`
    uniform sampler2D art;uniform vec3 actor;
    in vec2 uv;out vec4 outColor;
    void main(){
      vec4 c=texture(art,uv);
      float edge=0.;
      for(int i=0;i<8;i++){
        float a=float(i)*.7854;
        edge=max(edge,texture(art,uv+vec2(cos(a),sin(a))*.009).a);
      }
      outColor=mix(vec4(.84,1.,1.,1.)*edge*actor.z,vec4(c.rgb,1.),c.a);
    }`;
  const floorVS=`
    out vec2 world;
    void main(){
      world=mix(vec2(-2400.,-2400.),vec2(2400.,390.),vec2(gl_VertexID%2,gl_VertexID/2));
      gl_Position=project(vec3(world.x,0.,world.y));
    }`;
  const floorFS=`
    in vec2 world;uniform float energy;out vec4 outColor;
    void main(){
      vec2 cell=world/46.;
      vec2 grid=abs(fract(cell-.5)-.5)/max(fwidth(cell),vec2(.001));
      float line=1.-smoothstep(.0,1.,min(grid.x,grid.y));
      float d=length(world);
      vec3 rgb=vec3(.13,.17,.21)+.067*line;
      rgb=mix(rgb,vec3(.055,.085,.12),smoothstep(160.,1120.,d));
      rgb+=vec3(.28,.45,.48)*energy*exp(-d*d/8400.);
      outColor=vec4(rgb,1.);
    }`;
  function init(){
    const canvas=document.createElement('canvas');
    canvas.width=960;canvas.height=400;
    const gl=canvas.getContext('webgl2',{alpha:true,antialias:true,premultipliedAlpha:true});
    if(!gl)throw Error('3D 蓄气需要 WebGL2');
    let yaw,tilt,x,y,age,cut;
    function make(v,f){
      const p=gl.createProgram();
      for(const [type,src] of [[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){
        const sh=gl.createShader(type);gl.shaderSource(sh,header+src);gl.compileShader(sh);
        if(!gl.getShaderParameter(sh,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(sh));
        gl.attachShader(p,sh);gl.deleteShader(sh);
      }
      gl.linkProgram(p);
      if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p));
      const u=Object.fromEntries('age cut focus right up eye pivot study field layer front actor art energy'.split(' ').map(k=>[k,gl.getUniformLocation(p,k)]));
      return ()=>{
        gl.useProgram(p);
        const a=Math.cos(yaw),b=Math.sin(yaw),c=Math.cos(tilt),d=Math.sin(tilt);
        gl.uniform3f(u.right,a,0,-b);gl.uniform3f(u.up,-b*d,c,-a*d);gl.uniform3f(u.eye,b*c,d,a*c);
        gl.uniform2f(u.pivot,study?0:x-480,study?0:200-y);
        gl.uniform1f(u.focus,study?1.26:1);gl.uniform1i(u.study,study);
        gl.uniform1f(u.age,age);gl.uniform1f(u.cut,cut);gl.uniform1i(u.field,1);
        return u;
      };
    }
    const sheet=make(surfaceVS,surfaceFS),sparks=make(sparkVS,surfaceFS);
    const actor=make(actorVS,actorFS),ground=make(floorVS,floorFS);
    gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
    const bytes=new Uint8Array(65536);let seed=903;
    for(let i=0;i<bytes.length;i++){seed=(Math.imul(seed,1664525)+1013904223)>>>0;bytes[i]=seed>>>24;}
    gl.texImage2D(gl.TEXTURE_2D,0,gl.R8,256,256,0,gl.RED,gl.UNSIGNED_BYTE,bytes);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    gl.activeTexture(gl.TEXTURE0);
    const textures=new WeakMap();
    function drawActor(im,pos,face,gain){
      if(!textures.has(im)){
        textures.set(im,gl.createTexture());gl.bindTexture(gl.TEXTURE_2D,textures.get(im));
        gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);
        gl.generateMipmap(gl.TEXTURE_2D);
      }
      gl.bindTexture(gl.TEXTURE_2D,textures.get(im));
      const u=actor();gl.uniform3f(u.actor,pos,face,gain);
      gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
    }
    const show=id=>!fx.hidden.has(id);
    function half(front){
      if(age<0||age>cut+.26)return;
      const pass=(layer,count)=>{
        const u=layer<4?sheet():sparks();
        gl.uniform1i(u.front,front);gl.uniform1i(u.layer,layer);
        gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,layer<4?322:18,count);
      };
      if(show(front?'front':'rear')&&age>.08)pass(0,80);
      if(show('sparks'))pass(5,58);
      if(show('wind')){
        if(age<.64)pass(1,5);
        if(age>.054&&age<1.44)pass(2,28);
        if(age<.112)pass(3,18);
      }
    }
    gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
    return (ctx,t,ax,ay,target,caster,rival)=>{
      x=ax;y=ay;age=t-fx.events.ignite;cut=fx.events.cut-fx.events.ignite;
      yaw=study?fx.yaw*Math.PI/180:0;tilt=study?.25:0;
      const gain=show('light')?Math.max(0,Math.min(1,(age+.06)*15,(cut+.12-age)*9)):0;
      if(study)gl.clearColor(.055,.085,.12,1);else gl.clearColor(0,0,0,0);
      gl.clear(gl.COLOR_BUFFER_BIT);
      if(study){gl.uniform1f(ground().energy,gain);gl.drawArrays(gl.TRIANGLE_STRIP,0,4);}
      else drawActor(rival,target-x,-1,0);
      half(false);drawActor(caster,0,1,gain);half(true);
      ctx.drawImage(canvas,0,0);
    };
  }
  let draw;
  fx.render=(...args)=>{draw??=init();draw(...args);};
})();

