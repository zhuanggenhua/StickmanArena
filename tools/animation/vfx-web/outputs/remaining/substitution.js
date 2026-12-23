// Replacement smoke. Two world-depth groups share one density atlas.
// Each group is composited once so adjacent billows merge before cel shading.
(()=>{
  'use strict';
  const W=336,H=288;
  function init(){
    const canvas=document.createElement('canvas');
    canvas.width=W*2;canvas.height=H;
    const gl=canvas.getContext('webgl2',{antialias:false,premultipliedAlpha:true});
    if(!gl)throw Error('替身烟雾需要 WebGL 2');
    const header=`#version 300 es
      precision highp float;
      uniform float t;
      const vec2 size=vec2(336.,288.);
    `;
    function program(v,f){
      const p=gl.createProgram();
      for(const [type,src] of [[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){
        const sh=gl.createShader(type);gl.shaderSource(sh,header+src);gl.compileShader(sh);
        if(!gl.getShaderParameter(sh,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(sh));
        gl.attachShader(p,sh);gl.deleteShader(sh);
      }
      gl.linkProgram(p);
      if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p));
      const time=gl.getUniformLocation(p,'t');
      return a=>{gl.useProgram(p);gl.uniform1f(time,a);};
    }
    const emit=program(`
      out vec2 offset;out float depth;
      float hash(float k){uint x=uint(k)*1664525u+1013904223u;x=(x^(x>>16u))*2246822519u;return float(x^(x>>13u))/4294967296.;}
      void main(){
        float i=float(gl_InstanceID),j=mod(i,24.),level=floor(i/24.);
        float nearSide=step(3.,level);
        float row=mod(level,3.)-1.;
        float u=j/23.,seed=i*13.+11.;
        float start=hash(seed)*.032;
        float age=max(t-start,0.);
        float open=1.-exp(-age*13.);
        float sweep=1.-exp(-age*4.);
        float a=.04+u*3.06;
        float spin=(level==4.?-1.:1.)*(sweep*2.1+.59*row+level*.17);
        float x=cos(a+spin*.22);
        float z=sin(a+spin*.22)*(nearSide*2.-1.);
        float sizeBias=.69+.43*hash(seed+4.);
        float drift=sin(a*4.+spin*3.+level);
        float roll=hash(seed+2.)*6.28+age*6.;
        float radius=21.+open*(34.+23.*hash(level+3.))+age*38.;
        vec2 center=vec2(x*radius, row*(28.+sweep*28.)+z*17.+age*39.);
        center.y+=drift*(3.+sweep*6.)-x*(9.+row*6.)+sin(roll)*4.;
        center.x+=sweep*row*17.+sweep*11.*sin(a+spin);
        if(level==4.)center.y-=13.*sweep;
        center.x+=cos(roll)*8.+sweep*drift*5.;
        float cut=.335+.15*cos(a*1.75+level)+.063*hash(seed+5.)+.038*row;
        if(level==4.)cut+=.083;
        if(nearSide<.5)cut-=.08;
        float fade=1.-smoothstep(max(.12,cut-.19),cut+.16,age);
        float r=(27.-open*9.+6.*cos(a*4.+spin+level))*
          sizeBias*fade*smoothstep(-.016,.049,t-start);
        if(i>=144.){
          // Short initial displacement masks the actual switch of sprites.
          nearSide=1.;
          float l=hash(seed+3.)*6.283;
          center=vec2(cos(l)*35.,sin(l)*51.)*(.6+open*.55);
          r=(34.+hash(seed)*10.)*(1.-smoothstep(.02,.135,t));
        }
        depth=.66+.23*hash(seed+8.);
        offset=vec2(gl_VertexID%2,gl_VertexID/2)*2.-1.;
        vec2 p=center+offset*r*vec2(1.55+sweep*.29,1.15);
        gl_Position=vec4(p/size*vec2(1.,2.)+vec2(nearSide-.5,0.),0.,1.);
      }`,`
      in vec2 offset;in float depth;out vec4 color;
      void main(){
        float d=max(0.,1.-dot(offset,offset));
        color=vec4(d*d*.34,d*depth,0.,0.);
      }`);
    const shade=program(`
      void main(){gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,0.,1.);}`,`
      uniform sampler2D field;out vec4 color;
      vec2 sampleField(vec2 p){return texture(field,p/(size*vec2(2.,1.))).rg;}
      void main(){
        vec2 p=gl_FragCoord.xy;
        vec2 sampleNow=sampleField(p);float d=sampleNow.r;
        float edge=smoothstep(.051,.098,d)*smoothstep(.11,.19,sampleNow.g);
        edge*=1.-smoothstep(.44,.715,t);if(edge<.001)discard;
        float shelter=sampleField(p+vec2(-3.,6.)).g;
        float large=sampleField(p+vec2(-6.,14.)).r;
        float left=sampleField(p+vec2(-3.,0.)).g;
        float right=sampleField(p+vec2(3.,0.)).g;
        float light=smoothstep(-.078,.025,.5*sampleNow.g+.25*(left+right)-shelter+.19*(d-large));
        float roll=smoothstep(.05,.22,d-large);
        float rear=1.-step(size.x,p.x);
        vec3 base=mix(vec3(.716,.727,.762),vec3(.994,1.,.987),max(light,roll));
        base-=rear*.086;
        base*=.91+.09*smoothstep(.06,.15,d);
        color=vec4(base*edge,edge);
      }`);
    const texture=gl.createTexture(),buffer=gl.createFramebuffer();
    gl.bindTexture(gl.TEXTURE_2D,texture);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA8,W*2,H,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    gl.bindFramebuffer(gl.FRAMEBUFFER,buffer);
    gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,texture,0);
    if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw Error('替身烟雾密度缓冲不可用');
    return t=>{
      gl.bindFramebuffer(gl.FRAMEBUFFER,buffer);gl.clear(gl.COLOR_BUFFER_BIT);
      gl.enable(gl.BLEND);gl.blendEquation(gl.MAX);
      emit(t);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,162);
      gl.disable(gl.BLEND);gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.clear(gl.COLOR_BUFFER_BIT);
      shade(t);gl.drawArrays(gl.TRIANGLES,0,3);
      return canvas;
    };
  }
  let render;
  window.substitutionSmoke=(ctx,x,y,age)=>{
    if(age<0||age>.715)return ()=>{};
    render??=init();
    const atlas=render(age);
    const layer=side=>ctx.drawImage(atlas,W*side,0,W,H,x-W/2,y-H/2,W,H);
    layer(0);
    return ()=>layer(1);
  };
})();
