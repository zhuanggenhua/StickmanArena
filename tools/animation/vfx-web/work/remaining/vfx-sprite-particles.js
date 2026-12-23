/* Shared WebGL2 instanced sprite materials. Emitters own timing and placement. */
(() => {
  const capacity = 256;
  const vertex = `#version 300 es
  layout(location=0) in vec4 placement; // xy, half-size xy
  layout(location=1) in vec4 state;     // angle, opacity, normalized life, type
  layout(location=2) in vec3 tint;      // heat, seed, brightness
  uniform vec2 resolution;
  uniform mat3 placementTransform;
  out vec2 uv;
  flat out vec4 material;
  flat out vec2 variation;
  void main(){
    vec2 corners[4]=vec2[4](vec2(-1,-1),vec2(1,-1),vec2(-1,1),vec2(1,1));
    uv=corners[gl_VertexID];
    float c=cos(state.x),s=sin(state.x);
    vec2 p=placement.xy+mat2(c,s,-s,c)*(uv*placement.zw);
    p=(placementTransform*vec3(p,1.0)).xy;
    gl_Position=vec4(p.x/resolution.x*2.0-1.0,1.0-p.y/resolution.y*2.0,0.0,1.0);
    material=vec4(state.yzw,tint.x);
    variation=tint.yz;
  }`;
  const fragment = `#version 300 es
  precision highp float;
  uniform vec4 tintOverride;
  in vec2 uv;
  flat in vec4 material;
  flat in vec2 variation;
  out vec4 color;

  float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
  }
  float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
  }
  vec3 palette(float heat){
    vec3 deep=vec3(.39,.085,.052), orange=vec3(1.0,.39,.064);
    vec3 yellow=vec3(1.0,.81,.27), white=vec3(1.0,.984,.86);
    vec3 rgb=mix(deep,orange,smoothstep(.04,.33,heat));
    rgb=mix(rgb,yellow,smoothstep(.35,.69,heat));
    return mix(rgb,white,smoothstep(.73,.95,heat));
  }
  float edge(float distance){
    float aa=max(.008,fwidth(distance)*.7);
    return 1.0-smoothstep(-aa,aa,distance);
  }
  void main(){
    float opacity=material.x, life=material.y, type=material.z, heat=material.w;
    vec2 p=uv;
    float alpha;
    if(type<.5){
      // A stretched hot grain, tapering at both ends and thinning with age.
      float width=(1.0-abs(p.x))*(.62+p.x*.33);
      alpha=edge(max(abs(p.y)-width,abs(p.x)-.98));
      heat+=max(0.0,p.x)*.15;
    }else if(type<1.5){
      // Compressed plasma in each carrier sprite; the front cap is the brightest.
      float distance=length(p*vec2(1.08,1.22))-.87;
      float detail=noise(p*5.5+vec2(variation.x*19.0,life*.55));
      alpha=edge(distance+(detail-.55)*.19);
      heat+=.51*(1.0-length(p-vec2(.21,.02)))-.16*detail;
    }else if(type<2.5){
      // A strip particle with a lit edge and a cooler underside. Erosion follows its UV.
      float bend=p.x*p.x*.36+p.x*.08;
      float tear=noise(vec2(p.x*10.0,variation.x*25.0));
      float width=pow(max(0.0,1.0-abs(p.x)),.62)*(.71+.23*tear);
      float cross=(p.y-bend)/max(width,.01);
      float dissolve=smoothstep(.40,1.0,life);
      float distance=max(abs(p.x)-.985,abs(p.y-bend)-width+(tear-.45)*.26+dissolve*.51);
      alpha=edge(distance);
      heat*=1.0-smoothstep(-.32,.46,cross);
      heat+=.16*tear;
    }else if(type<3.5){
      float radius=length(p);
      alpha=(1.0-smoothstep(.03,1.0,radius))*(1.0-radius*.54);
    }else{
      // Velocity-aligned splash particle. The wide root stays inside the
      // incandescent nucleus while the tip grows outward and then tears away.
      float along=(p.x+1.0)*.5;
      float width=pow(max(0.0,1.0-along),1.12);
      alpha=edge(max(abs(p.y)-width,abs(p.x)-.995));
    }
    alpha*=opacity;
    if(alpha<.003)discard;
    vec3 rgb=palette(heat);
    if(type>3.5){
      float along=(p.x+1.0)*.5;
      float inside=1.0-abs(p.y)/max(.001,pow(1.0-along,1.12));
      rgb=mix(vec3(1.,.84,.075),vec3(1.,1.,.94),smoothstep(.08,.60,inside));
    }
    rgb=mix(rgb,tintOverride.rgb,tintOverride.a);
    color=vec4(rgb*alpha*variation.y,alpha);
  }`;

  function createRenderer({tint=[0,0,0,0]}={}) {
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = 1;
    const gl = canvas.getContext('webgl2', {
      alpha: true, premultipliedAlpha: true, depth: false, antialias: false
    });
    if (!gl) throw new Error('WebGL2 不可用');
    function compile(type, source) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
      return shader;
    }
    const program = gl.createProgram();
    const shaders = [compile(gl.VERTEX_SHADER,vertex), compile(gl.FRAGMENT_SHADER,fragment)];
    for (const shader of shaders) gl.attachShader(program,shader);
    gl.linkProgram(program);
    for (const shader of shaders) gl.deleteShader(shader);
    if (!gl.getProgramParameter(program,gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    gl.uniform4fv(gl.getUniformLocation(program,'tintOverride'),tint);
    const resolution=gl.getUniformLocation(program,'resolution');
    const placementTransform=gl.getUniformLocation(program,'placementTransform');
    const matrix=new Float32Array(9);
    const buffer = gl.createBuffer();
    const data = new Float32Array(capacity*11);
    gl.bindVertexArray(gl.createVertexArray());
    gl.bindBuffer(gl.ARRAY_BUFFER,buffer);
    gl.bufferData(gl.ARRAY_BUFFER,data.byteLength,gl.DYNAMIC_DRAW);
    for (const [index,count,offset] of [[0,4,0],[1,4,16],[2,3,32]]) {
      gl.enableVertexAttribArray(index);
      gl.vertexAttribPointer(index,count,gl.FLOAT,false,44,offset);
      gl.vertexAttribDivisor(index,1);
    }
    gl.enable(gl.BLEND);
    gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
    let count = 0;
    return {
      emit(x,y,halfWidth,halfHeight,angle,opacity,life,type,heat,seed=0,brightness=1) {
        if (opacity<=.001 || count>=capacity) return;
        let i=count++*11;
        data[i++]=x; data[i++]=y; data[i++]=halfWidth; data[i++]=halfHeight;
        data[i++]=angle; data[i++]=opacity; data[i++]=life; data[i++]=type;
        data[i++]=heat; data[i++]=seed; data[i]=brightness;
      },
      composite(ctx) {
        if (!count) return;
        // Render directly in the actual game viewport. Local particle extents
        // no longer hit a hidden 416px square around each emission point.
        if(canvas.width!==ctx.canvas.width||canvas.height!==ctx.canvas.height){
          canvas.width=ctx.canvas.width;canvas.height=ctx.canvas.height;
          gl.viewport(0,0,canvas.width,canvas.height);
        }
        const m=ctx.getTransform();
        matrix.set([m.a,m.b,0,m.c,m.d,0,m.e,m.f,1]);
        gl.uniform2f(resolution,canvas.width,canvas.height);
        gl.uniformMatrix3fv(placementTransform,false,matrix);
        gl.clear(gl.COLOR_BUFFER_BIT);
        gl.bufferSubData(gl.ARRAY_BUFFER,0,data,0,count*11);
        gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,count);
        ctx.save();ctx.resetTransform();ctx.drawImage(canvas,0,0);ctx.restore();
        count=0;
      },
      lost() { return gl.isContextLost(); }
    };
  }

  window.makeVfxSpriteParticles = createRenderer;
})();
