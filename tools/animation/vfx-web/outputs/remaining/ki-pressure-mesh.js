/* Open conical mesh bands with scrolling grayscale masks and independent
 * emissive/dark cutoffs, following Harry Alisavakis' VFX material breakdown. */
(() => {
  const params=new URLSearchParams(location.search);
  if(params.get('id')!=='113' || params.get('hitfx')!=='mesh')return;
  const source = document.currentScript.src;
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 512;
  const gl = canvas.getContext('webgl2', {alpha:true,premultipliedAlpha:true,antialias:true});
  window.kiPressureReady = Promise.resolve();
  if (!gl) return;
  const vertex = `#version 300 es
    precision highp float;
    in vec2 grid;
    uniform float age, radius, tilt, spin, phase, bright, span, roll, stretch;
    out vec2 uv;
    out float depth;
    out vec3 surface;
    void main(){
      float a=grid.x*span+phase;
      float taper=smoothstep(0.,.14,grid.x)*(1.-smoothstep(.82,1.,grid.x));
      float r=radius*(.04+grid.y*.96);
      vec3 p=vec3(cos(a)*r,sin(a)*r,
        grid.y*(1.-grid.y)*radius*2.2*taper);
      float cx=cos(tilt),sx=sin(tilt);
      p.yz=mat2(cx,sx,-sx,cx)*p.yz;
      p.x*=stretch;
      float cz=cos(roll),sz=sin(roll);
      p.xy=mat2(cz,sz,-sz,cz)*p.xy;
      p.x+=p.z*.15;
      gl_Position=vec4(p.x/256.,-p.y/256.,p.z/512.,1.);
      uv=grid;depth=p.z;surface=p;
    }`;
  const fragment = `#version 300 es
    precision highp float;
    uniform sampler2D mask, rays;
    uniform float age, phase, front, bright, fade, cutoff, center, ribbon;
    in vec2 uv;
    in float depth;
    in vec3 surface;
    out vec4 color;
    void main(){
      if((front>.5)!=(depth>0.))discard;
      float endMask=smoothstep(0.,.015,uv.x)*(1.-smoothstep(.985,1.,uv.x));
      // Picaut 17:47-20:28: radial gradient moves over a fixed-noise field.
      // Geometry spans the full disk, not a pre-shaped outer shell.
      float n=texture(mask,vec2(uv.x*1.5+phase*.13,uv.y*.65+phase*.17)).r;
      float wave=max(0.,1.-abs(uv.y-center)/(ribbon>.5?.16:(bright>.5?.20:.31)));
      float outer=1.-smoothstep(.86,1.,uv.y);
      float spikes=texture(rays,vec2(uv.y-center+.25,uv.x*1.3-age*2.+phase)).r;
      float field=wave*spikes*2.15*mix(.48,1.45,n)*outer;
      float edge=field-cutoff;
      float aa=max(fwidth(edge),.003);
      float alpha=smoothstep(-aa,aa,edge)*endMask*fade;
      if(alpha<.01)discard;
      vec3 rgb=vec3(.21,.12,.13);
      if(bright>.5)rgb=mix(vec3(1.,.75,.045),vec3(1.,.98,.49),
          step(.13,edge));
      else{
        float rim=(1.-smoothstep(.055,.18,edge))*clamp((.14-age)/.055,0.,1.);
        rgb=mix(rgb,vec3(1.,.94,.26),rim);
      }
      color=vec4(rgb*alpha,alpha);
    }`;
  function shader(type, code) {
    const result=gl.createShader(type);gl.shaderSource(result,code);gl.compileShader(result);
    if(!gl.getShaderParameter(result,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(result));
    return result;
  }
  const program=gl.createProgram();
  gl.attachShader(program,shader(gl.VERTEX_SHADER,vertex));
  gl.attachShader(program,shader(gl.FRAGMENT_SHADER,fragment));
  gl.linkProgram(program);
  if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw new Error(gl.getProgramInfoLog(program));
  gl.useProgram(program);
  const mesh=[];
  for(let i=0;i<128;i++){
    for(let j=0;j<20;j++){
      const a=i/128,b=(i+1)/128,v=j/20,w=(j+1)/20;
      mesh.push(a,v,b,v,a,w,a,w,b,v,b,w);
    }
  }
  const buffer=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,buffer);
  gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(mesh),gl.STATIC_DRAW);
  const attribute=gl.getAttribLocation(program,'grid');
  gl.enableVertexAttribArray(attribute);gl.vertexAttribPointer(attribute,2,gl.FLOAT,false,0,0);
  const uniforms=Object.fromEntries(['age','radius','tilt','spin','phase','front','bright','fade','cutoff','span','roll','stretch','center','ribbon'].map(n=>[n,gl.getUniformLocation(program,n)]));
  gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
  window.kiPressureReady=Promise.all([
    ['mask','author-noise.png'],['rays','author-rays.png']
  ].map(async ([name,file],unit)=>{
    const image=new Image();
    const url=new URL('art/ki-impact-flipbook/'+file,source);
    url.searchParams.set('v',window.remainingRevision);image.src=url;
    await image.decode();
    const texture=gl.createTexture();
    gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(gl.TEXTURE_2D,texture);
    for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,axis,gl.REPEAT);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,true);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);
    gl.useProgram(program);gl.uniform1i(gl.getUniformLocation(program,name),unit);
  }));
  const clamp=x=>Math.max(0,Math.min(1,x));
  const rings=[
    {radius:155,tilt:.78,phase:-3.25,span:4.65,roll:.28,stretch:1.20,spin:1.5,delay:0,ribbon:0},
    {radius:106,tilt:1.15,phase:.06,span:2.40,roll:.35,stretch:1.08,spin:-1.8,delay:.009,ribbon:1}
  ];
  window.kiPressureMesh={
    draw(ctx,age,front){
      gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT);
      gl.useProgram(program);gl.uniform1f(uniforms.front,front?1:0);
      for(const ring of rings){
        const t=age-ring.delay;
        if(t<0||t>.32)continue;
        for(const bright of [0,1]){
          if(ring.ribbon && !bright)continue;
          // The light tears vanish ahead of the lingering dark band.
          const fade=bright?clamp((.17-t)/.065):clamp((.31-t)/.13);
          if(!fade)continue;
          const travel=1-Math.exp(-t/.065);
          const values={age:t,radius:ring.radius,tilt:ring.tilt,
            spin:ring.spin,phase:ring.phase,span:ring.span,roll:ring.roll,stretch:ring.stretch,ribbon:ring.ribbon,bright,fade,
            center:bright?.075+1.18*travel:.02+1.12*travel,
            cutoff:.43+clamp((t-.14)/.14)*.22};
          for(const [name,value] of Object.entries(values))gl.uniform1f(uniforms[name],value);
          gl.drawArrays(gl.TRIANGLES,0,mesh.length/2);
        }
      }
      ctx.drawImage(canvas,-256,-256);
    }
  };
})();
