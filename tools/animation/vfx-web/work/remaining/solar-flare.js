/* 120 Taiyoken: face emitter, light shafts, optical exposure. No impact sprites. */
(() => {
  if (new URLSearchParams(location.search).get('id') !== '120') return;
  const hidden = new Set();
  const events = {begin:0,prepare:.32,flare:.83,spread:.93,exposed:1.196667,white:1.363333,recover:1.463333,clear:1.596667};
  const clamp = x => Math.max(0,Math.min(1,x));
  const smooth = x => {x=clamp(x);return x*x*(3-2*x);};
  const rand = n => {const q=Math.sin(n*42.713+9.2)*43758.54;return q-Math.floor(q);};
  const rays = Array.from({length:24},(_,i)=>({
    angle:i*2.399963+rand(i)*.21,
    length:280+rand(i+4)*640,
    width:i%5===0?5+rand(i)*8:1.6+rand(i+13)*4.2,
    delay:rand(i+8)*.075,
    life:.33+rand(i+17)*.18,
    seed:rand(i+19)
  }));
  const canvas=document.createElement('canvas');
  const gl=canvas.getContext('webgl2',{alpha:true,premultipliedAlpha:true,depth:false,antialias:false});
  let particles,program,uniforms;
  function shader(type,source){
    const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);
    if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(s));
    return s;
  }
  try{
    if(!gl)throw new Error('WebGL2 不可用');
    particles=window.makeVfxSpriteParticles({tint:[1,.995,.96,1]});
    const vs=shader(gl.VERTEX_SHADER,`#version 300 es
      void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0.,1.);}`);
    const fs=shader(gl.FRAGMENT_SHADER,`#version 300 es
      precision highp float;
      uniform vec2 resolution,origin;
      uniform float age,showFace,showVeil;
      out vec4 color;
      float ramp(float a,float b,float t){return smoothstep(a,b,t);}
      void main(){
        vec2 p=vec2(gl_FragCoord.x,resolution.y-gl_FragCoord.y)-origin;
        float r=length(p);
        // A radiometric falloff, growing from the actual face position. The
        // late optical veil affects the view, independently of the cast radius.
        float start=ramp(0.,.07,age), decay=1.-ramp(.40,.766667,age);
        float radius=mix(10.,210.,ramp(.025,.30,age));
        float halo=exp(-r*r/(radius*radius))*start*decay;
        float coreRadius=mix(12.,30.,ramp(0.,.20,age));
        float core=exp(-r*r/(coreRadius*coreRadius))*start*decay;
        // The original keeps a warm-grey shoulder while the opposite side is
        // almost white. A two-stage rise and a travelling recovery prevent a
        // repeated opaque white card during the strongest exposure.
        float screenX=gl_FragCoord.x/resolution.x;
        float cover=.83*ramp(.075,.366667,age)+.17*ramp(.366667,.533333,age);
        float recovery=1.-ramp(.59+.06*screenX,.70+.06*screenX,age);
        float shoulder=.86+.12*smoothstep(0.,1.,screenX);
        float veil=cover*recovery*shoulder*showVeil;
        float face=(1.-exp(-halo*1.6-core*4.))*showFace;
        float alpha=1.-(1.-face)*(1.-veil);
        vec3 warm=mix(vec3(1.,.98,.88),vec3(1.,1.,.98),max(core,veil));
        color=vec4(warm*alpha,alpha);
      }`);
    program=gl.createProgram();gl.attachShader(program,vs);gl.attachShader(program,fs);gl.linkProgram(program);
    gl.deleteShader(vs);gl.deleteShader(fs);
    if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw new Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);gl.bindVertexArray(gl.createVertexArray());
    uniforms=Object.fromEntries(['resolution','origin','age','showFace','showVeil'].map(k=>[k,gl.getUniformLocation(program,k)]));
  }catch(error){
    window.solarFlareError=error;
    console.error('120 太阳拳初始化失败',error);
  }
  function draw(ctx,{x,y,t,dir=1}){
    if(window.solarFlareError)throw window.solarFlareError;
    if(gl.isContextLost()||particles.lost())throw new Error('120 WebGL2 上下文丢失');
    const age=t-events.flare;
    if(age<-.075||t>=events.clear)return;
    // solar-pose.png uses its own registered 440px source canvas. The face is
    // (230,190), independent of the opponent, dash endpoint or screen centre.
    const face={x:x+dir*3.44,y:y-85.49};
    if(!hidden.has('rays')){
      ctx.save();ctx.translate(face.x,face.y);
      for(const ray of rays){
        const u=age-ray.delay;
        if(u<0||u>ray.life)continue;
        const life=u/ray.life, fade=smooth(u/.028)*(1-smooth((life-.36)/.64));
        const front=38+ray.length*(1-Math.exp(-u/.065));
        const root=8+smooth((life-.42)/.58)*90;
        const length=Math.max(0,front-root),middle=(root+front)*.5;
        const angle=ray.angle+u*(ray.seed-.5)*.05;
        const width=ray.width*(1-life*.65);
        particles.emit(Math.cos(angle)*middle,Math.sin(angle)*middle,length*.5,width*4,angle,fade*.30,life,3,1,ray.seed);
        if(ray.width<6)particles.emit(Math.cos(angle)*middle,Math.sin(angle)*middle,length*.5,width*.45,angle,fade*.48,life,4,1,ray.seed);
      }
      particles.composite(ctx);ctx.restore();
    }
    if(canvas.width!==ctx.canvas.width||canvas.height!==ctx.canvas.height){
      canvas.width=ctx.canvas.width;canvas.height=ctx.canvas.height;
      gl.viewport(0,0,canvas.width,canvas.height);
    }
    const m=ctx.getTransform(),px=m.a*face.x+m.c*face.y+m.e,py=m.b*face.x+m.d*face.y+m.f;
    gl.uniform2f(uniforms.resolution,canvas.width,canvas.height);
    gl.uniform2f(uniforms.origin,px,py);gl.uniform1f(uniforms.age,age);
    gl.uniform1f(uniforms.showFace,hidden.has('face')?0:1);
    gl.uniform1f(uniforms.showVeil,hidden.has('veil')?0:1);
    gl.drawArrays(gl.TRIANGLES,0,3);
    ctx.save();ctx.resetTransform();ctx.drawImage(canvas,0,0);ctx.restore();
  }
  window.solarFlareFX={draw,events,hidden,renderer:'WebGL2 实例光束＋独立曝光材质'};
})();
