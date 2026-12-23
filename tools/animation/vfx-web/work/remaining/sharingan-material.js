/* Texture-based Sharingan optical material. Does not draw the tomoe or iris.
 * Stable generated identity texture -> angular motion blur -> emissive bloom.
 */
(() => {
  if(new URLSearchParams(location.search).get('id')!=='121')return;
  window.makeSharinganMaterial=image=>{
    const canvas=document.createElement('canvas');
    const gl=canvas.getContext('webgl2',{alpha:true,premultipliedAlpha:true,depth:false,antialias:false});
    if(!gl)throw new Error('Sharingan material requires WebGL2');
    const vertex=`#version 300 es
    void main(){
      vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
      gl_Position=vec4(p*2.-1.,0.,1.);
    }`;
    const fragment=`#version 300 es
    precision highp float;
    uniform sampler2D identity;
    uniform vec2 resolution,center,radius;
    uniform float angle,blurAngle;
    out vec4 color;
    vec4 source(vec2 p,float a){
      float c=cos(a),s=sin(a);
      vec2 uv=mat2(c,-s,s,c)*p*.34+.5;
      if(any(lessThan(uv,vec2(0.)))||any(greaterThan(uv,vec2(1.))))return vec4(0.);
      vec4 t=texture(identity,uv);
      // Dark pupil/tomoe stay dark. The source red surface supplies all shapes;
      // the edge receives more emission than the interior, as in the game.
      float edgeGain=mix(.54,1.63,smoothstep(.52,.96,length(p)));
      float red=t.r*t.a*edgeGain;
      // The generated identity has a black outline. At the luminous perimeter
      // its coverage must yield to scatter; internal dark tomoe remain opaque.
      float luminousEdge=smoothstep(.89,.99,length(p));
      float alpha=t.a*mix(1.,smoothstep(.015,.22,t.r),luminousEdge);
      return vec4(vec3(red,red*.004,red*.012),alpha);
    }
    vec4 movingSource(vec2 p){
      vec4 sum=vec4(0.);float total=0.;
      for(int i=-3;i<=3;i++){
        float w=4.-abs(float(i));
        sum+=source(p,angle+float(i)/3.*blurAngle)*w;total+=w;
      }
      return sum/total;
    }
    void main(){
      vec2 pixel=vec2(gl_FragCoord.x,resolution.y-gl_FragCoord.y);
      vec2 p=(pixel-center)/radius;
      if(any(greaterThan(abs(p),vec2(1.65)))){color=vec4(0.);return;}
      vec2 dx=vec2(2.2/radius.x,0.),dy=vec2(0.,2.2/radius.y);
      vec4 body=movingSource(p)*.36+(movingSource(p+dx)+movingSource(p-dx)+movingSource(p+dy)+movingSource(p-dy))*.16;
      color=vec4(min(body.rgb,vec3(1.)),body.a);
    }`;
    const blurFragment=`#version 300 es
    precision highp float;
    uniform sampler2D source;
    uniform vec2 resolution,stepSize;
    out vec4 color;
    void main(){
      vec2 uv=gl_FragCoord.xy/resolution;
      color=texture(source,uv)*.2270270270;
      color+=(texture(source,uv+stepSize*1.3846153846)+texture(source,uv-stepSize*1.3846153846))*.3162162162;
      color+=(texture(source,uv+stepSize*3.2307692308)+texture(source,uv-stepSize*3.2307692308))*.0702702703;
    }`;
    const compositeFragment=`#version 300 es
    precision highp float;
    uniform sampler2D base,blurred;
    uniform vec2 resolution,layers;
    uniform float opacity;
    out vec4 color;
    void main(){
      vec2 uv=gl_FragCoord.xy/resolution;
      vec4 body=texture(base,uv),soft=texture(blurred,uv);
      // Optical scatter comes from the rendered red texture, never a drawn ring.
      // Suppress interior spill so the black pupil and three marks survive.
      vec3 bloom=soft.rgb*layers.y*2.8*mix(1.,.09,body.a*layers.x);
      vec3 rgb=min(body.rgb*layers.x+bloom,vec3(1.));
      float alpha=max(body.a*layers.x,clamp(max(bloom.r,max(bloom.g,bloom.b)),0.,1.));
      color=vec4(rgb*opacity,alpha*opacity);
    }`;
    const compile=(type,source)=>{
      const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);
      if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(s));
      return s;
    };
    const makeProgram=fragmentSource=>{
      const p=gl.createProgram();
      for(const [type,source]of [[gl.VERTEX_SHADER,vertex],[gl.FRAGMENT_SHADER,fragmentSource]]){
        const s=compile(type,source);gl.attachShader(p,s);gl.deleteShader(s);
      }
      gl.linkProgram(p);if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw new Error(gl.getProgramInfoLog(p));
      return p;
    };
    const program=makeProgram(fragment),blurProgram=makeProgram(blurFragment),compositeProgram=makeProgram(compositeFragment);
    gl.bindVertexArray(gl.createVertexArray());
    const texture=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,texture);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
    gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);
    const locations=(p,names)=>Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(p,n)]));
    const u=locations(program,['identity','resolution','center','radius','angle','blurAngle']);
    const blur=locations(blurProgram,['source','resolution','stepSize']);
    const composite=locations(compositeProgram,['base','blurred','resolution','layers','opacity']);
    const targets=Array.from({length:3},()=>({texture:gl.createTexture(),framebuffer:gl.createFramebuffer()}));
    function resizeTargets(width,height){
      for(const t of targets){
        gl.bindTexture(gl.TEXTURE_2D,t.texture);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
        gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,width,height,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
        gl.bindFramebuffer(gl.FRAMEBUFFER,t.framebuffer);
        gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t.texture,0);
        if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw new Error('Sharingan optical target incomplete');
      }
    }
    return {draw(ctx,{x,y,rx,ry,angle,opacity,blurAngle,body=true,glow=true}){
      if(gl.isContextLost())throw new Error('Sharingan material context lost');
      if(canvas.width!==ctx.canvas.width||canvas.height!==ctx.canvas.height){
        canvas.width=ctx.canvas.width;canvas.height=ctx.canvas.height;gl.viewport(0,0,canvas.width,canvas.height);
        resizeTargets(canvas.width,canvas.height);
      }
      gl.useProgram(program);gl.bindFramebuffer(gl.FRAMEBUFFER,targets[0].framebuffer);
      gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,texture);gl.uniform1i(u.identity,0);
      gl.uniform2f(u.resolution,canvas.width,canvas.height);gl.uniform2f(u.center,x,y);
      gl.uniform2f(u.radius,rx,ry);gl.uniform1f(u.angle,angle);gl.uniform1f(u.blurAngle,blurAngle);
      gl.drawArrays(gl.TRIANGLES,0,3);
      gl.useProgram(blurProgram);gl.uniform1i(blur.source,0);gl.uniform2f(blur.resolution,canvas.width,canvas.height);
      for(const [source,target,dx,dy]of [[0,1,6/canvas.width,0],[1,2,0,6/canvas.height]]){
        gl.bindFramebuffer(gl.FRAMEBUFFER,targets[target].framebuffer);gl.bindTexture(gl.TEXTURE_2D,targets[source].texture);
        gl.uniform2f(blur.stepSize,dx,dy);gl.drawArrays(gl.TRIANGLES,0,3);
      }
      gl.useProgram(compositeProgram);gl.bindFramebuffer(gl.FRAMEBUFFER,null);
      gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,targets[0].texture);gl.uniform1i(composite.base,0);
      gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,targets[2].texture);gl.uniform1i(composite.blurred,1);
      gl.uniform2f(composite.resolution,canvas.width,canvas.height);gl.uniform2f(composite.layers,body?1:0,glow?1:0);gl.uniform1f(composite.opacity,opacity);
      gl.drawArrays(gl.TRIANGLES,0,3);ctx.drawImage(canvas,0,0);
    }};
  };
})();
