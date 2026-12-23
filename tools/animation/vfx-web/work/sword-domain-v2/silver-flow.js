// Screen-space extrusion of time-sampled world paths. The stage draws the
// actor between the two passes. The same depth cut is used for steel and light.
window.createSilverFlow=function(image){
  const canvas=document.createElement('canvas');canvas.width=960;canvas.height=400;
  const gl=canvas.getContext('webgl2',{alpha:true,premultipliedAlpha:true,antialias:true});
  if(!gl)return null;
  const prog=gl.createProgram();
  function compile(kind,src){
    const sh=gl.createShader(kind);gl.shaderSource(sh,src);gl.compileShader(sh);
    if(!gl.getShaderParameter(sh,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(sh));
    gl.attachShader(prog,sh);gl.deleteShader(sh);
  }
  compile(gl.VERTEX_SHADER,`#version 300 es
    layout(location=0) in vec4 posUV;
    layout(location=1) in vec4 state;
    out vec2 uv;out vec4 v;
    void main(){gl_Position=vec4(posUV.x/480.-1.,1.-posUV.y/200.,0.,1.);uv=posUV.zw;v=state;}`);
  compile(gl.FRAGMENT_SHADER,`#version 300 es
    precision highp float;
    uniform sampler2D steel;
    uniform float side;
    in vec2 uv;in vec4 v;out vec4 outColor;
    void main(){
      if(side>0.&&v.x<0.||side<0.&&v.x>=0.)discard;
      float a=v.y;float y=abs(uv.y);
      vec3 c=vec3(.94,.98,1.);
      if(v.z<.5){
        // A fine core over a soft falloff, tapered by the age of each sample.
        float w=.09+.11*uv.x;
        a*=smoothstep(0.,.66,uv.x)*(.78*exp(-y*y/(w*w))+.23*exp(-6.*y*y));
      }else if(v.z<1.5){
        vec4 tex=texture(steel,vec2(uv.x,uv.y*.5+.5));
        float l=dot(tex.rgb,vec3(.3,.59,.11));
        float glint=smoothstep(.31,.36,uv.x);
        c=mix(vec3(.10,.13,.18)+l*.58,vec3(.72,.8,.88)+l*.36,glint);
        c+=v.w*.17;
        a*=tex.a;
      }else if(v.z<2.5){
        float r=length(vec2(uv.x*2.-1.,uv.y));
        a*=max(0.,exp(-3.8*r*r)-.023);c=vec3(.09,.13,.18);
      }else{
        float u=uv.x*2.-1.;
        float d=u*u+y*y;
        a*=max(0.,exp(-5.*d)+.43*exp(-23.*d)-.007);
      }
      a=clamp(a,0.,1.);outColor=vec4(min(c,vec3(1.))*a,a);
    }`);
  gl.linkProgram(prog);
  if(!gl.getProgramParameter(prog,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(prog));
  gl.useProgram(prog);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
  const side=gl.getUniformLocation(prog,'side'),buf=gl.createBuffer(),tex=gl.createTexture();
  gl.bindTexture(gl.TEXTURE_2D,tex);
  gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);
  gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
  for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,axis,gl.CLAMP_TO_EDGE);
  gl.bindBuffer(gl.ARRAY_BUFFER,buf);
  for(let i=0;i<2;i++){gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,4,gl.FLOAT,false,32,i*16)}
  let data=new Float32Array(65536),n=0;
  function point(p,sign,kind,a,light){
    if(n+8>data.length){const old=data;data=new Float32Array(n*2);data.set(old)}
    data[n++]=p.x+p.dx*sign;data[n++]=p.y+p.dy*sign;data[n++]=p.u;data[n++]=sign;
    data[n++]=p.z;data[n++]=a;data[n++]=kind;data[n++]=light;
  }
  function strip(p,q,k,a,light=0){
    point(p,-1,k,a,light);point(q,-1,k,a,light);point(p,1,k,a,light);
    point(p,1,k,a,light);point(q,-1,k,a,light);point(q,1,k,a,light);
  }
  function sprite(x,y,z,r,w,theta,kind,a,light=0,endZ=z){
    const c=Math.cos(theta),s=Math.sin(theta),dx=-s*w,dy=c*w;
    strip({x:x-c*r,y:y-s*r,z,dx,dy,u:0},{x:x+c*r,y:y+s*r,z:endZ,dx,dy,u:1},kind,a,light);
  }
  function trail(nodes,width,a){
    let prev;
    for(let i=0;i<nodes.length;i++){
      const p=nodes[i],l=nodes[i-1]||p,r=nodes[i+1]||p;
      const vx=r.x-l.x,vy=r.y-l.y,k=width*(.39+.61*p.w)/(Math.hypot(vx,vy)||1);
      const cur={x:p.x,y:p.y,z:p.z,dx:-vy*k,dy:vx*k,u:p.w};
      if(prev)strip(prev,cur,0,a);
      prev=cur;
    }
  }
  function flush(ctx,pass){
    if(!n)return;
    gl.uniform1f(side,pass==='ground'?0:pass==='front'?1:-1);
    gl.clear(gl.COLOR_BUFFER_BIT);gl.bufferData(gl.ARRAY_BUFFER,data.subarray(0,n),gl.STREAM_DRAW);
    gl.drawArrays(gl.TRIANGLES,0,n/8);n=0;ctx.drawImage(canvas,0,0);
  }
  return {sprite,trail,flush};
};
