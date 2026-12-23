// 003. Deterministic WebGL2 emitter. Two half-viewports share one clock,
// so the actor can sit between rear emission and translucent foreground.
(() => {
  'use strict';
  const W=544,H=384,floor=344;
  const zero=new URLSearchParams(location.search).get('chargeStyle')==='zero';
  const hidden=new Set();
  const begin=2/3, end=.4+52/30;
  const events={ready:.4, ignite:begin, sweep:.4+10/30, crest:.4+14/30,
    hold:.4+25/30, cut:end, clear:2.4};
  const header=`#version 300 es
    precision highp float;
    uniform float age,stop;
    uniform int front;
    const vec2 size=vec2(${W}.,${H}.);
    const vec2 foot=vec2(${W/2}.,${H-floor}.);
    vec4 project(vec2 p){return vec4((p+foot)/size*2.-1.,0.,1.);}
    float hash(float x){uint v=uint(x)*1664525u+1013904223u;v=(v^(v>>16u))*2246822519u;return float(v^(v>>13u))/4294967296.;}
  `;
  const quad=`void main(){
    gl_Position=vec4(vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.),0.,1.);
  }`;
  const veil=`
    uniform sampler2D field;
    uniform bool light,plasma;
    out vec4 color;
    float noise(vec2 p){
      vec2 q=floor(p),f=fract(p);
      return texture(field,(q+.5+f*f*(3.-2.*f))/256.).r;
    }
    void main(){
      vec2 p=gl_FragCoord.xy-foot-vec2(float(front)*size.x,0.);
      float x=p.x,y=p.y;
      float launch=1.-smoothstep(.11,.43,age);
      float live=smoothstep(-.07,.016,age)*(1.-smoothstep(stop,stop+.24,age));
      float release=smoothstep(stop-.027,stop+.101,age);
      vec3 rgb=vec3(0.);
      float opacity=0.;
      if(light){
        vec2 d=p/vec2(75.,11.);
        float ground=exp(-dot(d,d)*1.35);
        d=(p-vec2(0.,100.))/vec2(62.,119.);
        float halo=exp(-dot(d,d)*1.15);
        rgb=live*(ground*vec3(.28,.72,.88)+halo*vec3(.05,.34,.82))*(1.+.43*launch);
        opacity=live*(.46*ground+.64*halo);
        if(front==1){rgb*=.45;opacity*=.23;}
      }
      if(plasma && abs(x)<100. && y> -6.){
        // Two independent, upward-advected scales with transverse shear.
        float seed=float(front)*53.;
        float t=age;
        vec2 uv=vec2(x/12.+seed,(y-520.*t)/30.);
        float wobble=noise(uv*.61+vec2(t*1.1,0.))-.5;
        uv.x+=.68*wobble+.27*(noise(uv*vec2(1.55,2.13)-t)-.5);
        float a=noise(uv);
        float b=noise(uv*vec2(2.34,2.1)-vec2(.09*t,t*4.9));
        float c=noise(uv*vec2(4.8,4.4)+vec2(.34*t,t*2.));
        float fine=noise(uv*vec2(9.8,8.3)-t);
        float h=(y-55.-release*65.)/181.;
        float density=.55*a+.28*b+.12*c+.05*fine;
        float radius=36.+4.*launch+6.*sin(h*3.)+8.*wobble;
        float axis=abs(x+10.*wobble)/radius;
        float heat=1.05-.53*axis*axis-.63*h*h+.21*launch-.26*(1.-smoothstep(0.,61.,y));
        heat+=1.74*(density-.5);
        // Fast glints along thin density ridges; the bright knots break away
        // independently from the slowly fading outer blue air.
        float ridge=1.-smoothstep(.016,.095,abs(a*.68+b*.32-.56));
        float flash=smoothstep(.45,.82,noise(vec2(uv.x*.62,uv.y*.94+t*3.2)+32.));
        float breaks=smoothstep(.0,.52,h)*(1.-launch);
        heat+=ridge*flash*.38-.16*breaks+.26*breaks*(b-.5);
        float strand=noise(vec2(x/4.+wobble+seed,(y-674.*t)/54.));
        heat+=(strand-.5)*.32;
        heat-=.13*smoothstep(.66,1.15,axis)*(1.-launch);
        // Stop creating new material at the feet. Detached cells finish moving.
        float open=smoothstep(-.036,.042,age+.022-y/2080.);
        float feed=1.-smoothstep(stop-.015,stop+.063,age-y/1450.-.20*(density-.46));
        float mask=open*feed*smoothstep(-3.,14.,y)*(1.-smoothstep(240.,319.,y));
        float blue=smoothstep(.035,.79,heat)*mix(.82,1.,launch);
        float cyan=smoothstep(.42,.68,heat+release*.38);
        float white=smoothstep(.65,1.07,heat+release*.22);
        vec3 tint=mix(vec3(.11,.43,.97),vec3(.13,.86,1.),cyan);
        tint=mix(tint,vec3(.88,1.,1.),white);
        float alpha=mask*blue*(1.-release);
        float residual=release*smoothstep(.53,.71,density+.11*(strand-.5))
          *smoothstep(0.,35.,y-(age-stop)*405.)*(1.-smoothstep(140.,279.,y))
          *(1.-smoothstep(32.,65.,abs(x)))*(1.-smoothstep(stop+.193,stop+.34,age));
        alpha+=residual*(1.-alpha);
        tint=mix(tint,vec3(.36,.88,1.),release);
        if(front==0){
          float shaft=smoothstep(.54,.85,strand)*smoothstep(.25,.63,density)*mask;
          rgb+=vec3(.18,.38,.53)*shaft*(1.-smoothstep(29.,60.,abs(x)))*(1.-release);
        }
        if(front==1){
          // Holes in the front sheet expose the actor even at peak intensity.
          float film=smoothstep(.32,.70,density+.073*axis);
          alpha*=.235+film*(.52+.20*launch);
        }
        rgb=rgb*(1.-alpha)+tint*alpha;
        rgb+=vec3(.10,.24,.28)*mask*cyan*(.34+.47*flash)*(1.-release)*(1.-smoothstep(stop,stop+.08,age));
        opacity+=alpha*(1.-opacity);
      }
      color=vec4(rgb,opacity);
    }`;
  // ZERO: noise-advection on a thin pressure shell. Keep the centre transparent.
  const shell=`
    uniform sampler2D field;
    uniform bool light,plasma;
    out vec4 color;
    float n(vec2 p){return texture(field,(p+.5)/256.).r-.5;}
    void main(){
      vec2 p=gl_FragCoord.xy-foot-vec2(float(front)*size.x,0.);
      float t=max(age,0.),off=max(0.,age-stop);
      float live=step(0.,age)*(1.-smoothstep(.04,.29,off));
      float open=smoothstep(.025,.18,t);
      float launch=1.-smoothstep(.036,.096,t);
      float y=p.y-150.*off;
      vec2 uv=vec2(p.x/14.,(y-338.*t)/34.);
      float gust=n(uv*.42)+.55*n(uv);
      float jag=n(uv*vec2(2.6,1.3))+.5*n(uv*vec2(5.4,2.3));
      float h=(y-88.)/94.;
      float x=p.x-8.*gust;
      float radius=length(vec2(x/69.,h));
      float barb=n(vec2((p.x-.12*p.y*sign(p.x))/8.,(y-t*441.)/51.));
      float tongues=pow(max(0.,barb+.5),4.)*(.14+.39*max(0.,h));
      float rim=radius+gust*.21+jag*.11;
      float edge=.098+.064*max(0.,h)-.038*gust+.07*jag;
      rim-=tongues*smoothstep(.88,1.11,radius);
      float shellMask=1.-smoothstep(edge,edge+.049,abs(rim-(.68+.32*open-.83*smoothstep(.0,.2,off))));
      float clipY=smoothstep(-30.,-9.,y);
      float broken=smoothstep(.04,.19,off);
      float intact=smoothstep(-.85,-.51,gust+jag*.6-broken);
      float corona=shellMask*clipY*open*intact;
      vec2 root=vec2(x*.38,y+6.);
      float ray=n(vec2(atan(root.y,root.x)*11.,t*12.));
      float baseBurst=1.-smoothstep(10.,15.,length(root)-23.*ray-5.*gust);
      float spike=0.;
      for(int i=0;i<11;i++){
        float f=float(i);
        float v=max(y,0.)/(158.+hash(f+42.)*260.);
        float w=(7.+30.*hash(f+1.))*sin(clamp(v,0.,1.)*3.14159);
        float gap=abs(p.x-(hash(f+3.)-.5)*.85*y);
        spike=max(spike,1.-smoothstep(w,w+1.7,gap));
      }
      float flash=launch*spike*smoothstep(-13.,0.,y)*(1.-smoothstep(289.,341.,y));
      float fill=light?(1.-smoothstep(.7,1.18,rim))*open*.59*(1.-broken):0.;
      float a=plasma?max(max(corona,baseBurst*open*intact),flash):0.;
      if(front==1){
        a*=max(1.-smoothstep(0.,16.,y),max(launch,.85*broken));
        fill*=.16;
      }
      vec4 shade=vec4(.76,.91,1.,1.)*fill;
      color=mix(shade,vec4(.93,1.,1.,1.),a)*live;
    }`;
  // Tapered emissions crossing at different depths on the first beat.
  const liftVS=`
    out float alpha;
    void main(){
      float i=float(gl_InstanceID),s=float(gl_VertexID/2)/112.;
      float flank=float(gl_VertexID%2)*2.-1.;
      float side=mod(i,2.)*2.-1.;
      float u=clamp((age-.032*floor(i/2.))/.44,0.,1.);
      float v=s+u*.91;
      float z=sin(3.8*v+i*.24);
      float w=pow(max(0.,sin(3.14159*s)),1.65)*(2.+10.*hash(i+21.));
      float x=side*(sin((3.35+hash(i+19.)*1.62)*v)*(.67+.45*hash(i+2.))*86.+w*flank);
      gl_Position=project(vec2(x,v*243.-14.));
      alpha=smoothstep(0.,.09,u)*(1.-smoothstep(.56,1.,u))*(front==1?step(z,0.):step(.0,z));
    }`;
  const sparkVS=`
    out vec2 uv;
    out float intensity;
    void main(){
      float i=float(gl_InstanceID+front*90)*11.;
      float life=.19+.29*hash(i+1.);
      float t=mod(age+life*hash(i+2.),life);
      float birth=age-t;
      float u=t/life,side=hash(i+3.)>.5?1.:-1.;
      float spread=hash(i+4.);
      float drift=side*(5.+20.*spread);
      vec2 center=vec2(side*(27.+spread*82.)+drift*u,
                      4.+hash(i+5.)*136.+(64.+67.*hash(i+6.))*u);
      vec2 v=normalize(vec2(drift,130.));
      float s=sin(3.14159*u);
      intensity=(birth<-.09||birth>=stop||age>stop+.35)?0.:s*(1.-smoothstep(stop+.05,stop+.35,age));
      uv=vec2(gl_VertexID%2,gl_VertexID/2)*2.-1.;
      vec2 p=center+v*(uv.y*(2.+7.*hash(i+7.)))+vec2(v.y,-v.x)*uv.x*(.9+1.5*hash(i+8.));
      gl_Position=project(p);
    }`;
  const sparkFS=`
    in vec2 uv;in float intensity;out vec4 color;
    void main(){
      float a=clamp(1.-length(uv),0.,1.)*intensity;
      color=vec4(.69,1.07,1.35,.37)*a;
    }`;
  // Expanding, inclined pressure ribbons projected around the actor.
  const windVS=`
    out float alpha;
    void main(){
      float id=float(gl_InstanceID/3),branch=float(gl_InstanceID%3);
      float l=float(gl_VertexID/2)/112.;
      float edge=float(gl_VertexID%2)*2.-1.;
      float t=age-.011-.047*id;
      float u=clamp(t/(.43+.019*id),0.,1.);
      float phase=id<.5?3.4:id<1.5?.5:5.4;
      float theta=(l-.55)*(2.92+.39*id)+u*(4.85+id*.61)+phase;
      float r=(37.+222.*pow(u,.69))*(.91+.052*id);
      float z=r*sin(theta);
      float weight=pow(max(0.,sin(l*3.141593)),1.23)*smoothstep(0.,.22,u);
      float y=25.+19.*id+u*(50.+id*26.)-z*.175+r*cos(theta)*(.053-.042*id);
      float width=weight*(2.3+8.2*sin(u*3.14))*(.82+.18*sin(theta*3.+id));
      float fork=branch==0.?0.:(branch==1.?1.:-1.);
      // Split off narrow strands near the fast leading ends.
      y+=fork*width*(.51+1.53*l);
      y+=edge*width*(branch==0.?1.:.18);
      gl_Position=project(vec2(r*cos(theta),y));
      alpha=smoothstep(.0,.072,u)*(1.-smoothstep(.67,1.,u))*smoothstep(.0,.07,weight)
        *(front==1?smoothstep(-3.,2.,z):1.-smoothstep(-3.,2.,z));
    }`;
  const windFS=`
    in float alpha;out vec4 color;
    void main(){color=vec4(.79,.85,.94,.84)*alpha;}
  `;
  function create(){
    const surface=document.createElement('canvas');
    surface.width=2*W;surface.height=H;
    const gl=surface.getContext('webgl2',{alpha:true,premultipliedAlpha:true,antialias:true,depth:false});
    if(!gl)throw Error('蓄气材质需要 WebGL 2');
    function program(v,f){
      const p=gl.createProgram();
      for(const [kind,src] of [[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){
        const sh=gl.createShader(kind);
        gl.shaderSource(sh,header+src);gl.compileShader(sh);
        if(!gl.getShaderParameter(sh,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(sh));
        gl.attachShader(p,sh);gl.deleteShader(sh);
      }
      gl.linkProgram(p);
      if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(p));
      const loc=key=>gl.getUniformLocation(p,key);
      return {p,age:loc('age'),stop:loc('stop'),front:loc('front'),light:loc('light'),plasma:loc('plasma')};
    }
    const lift=zero?program(liftVS,windFS):null;
    const plasma=program(quad,zero?shell:veil),sparks=program(sparkVS,sparkFS),wind=program(windVS,windFS);
    const data=new Uint8Array(256*256);
    let seed=41011;
    for(let i=0;i<data.length;i++){seed=(Math.imul(1664525,seed)+1013904223)>>>0;data[i]=seed>>>24;}
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
    gl.texImage2D(gl.TEXTURE_2D,0,gl.R8,256,256,0,gl.RED,gl.UNSIGNED_BYTE,data);
    for(const filter of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,filter,gl.LINEAR);
    gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
    return (age,stop)=>{
      gl.clear(gl.COLOR_BUFFER_BIT);
      for(let front=0;front<=1;front++){
        gl.viewport(front*W,0,W,H);
        function use(m){
          gl.useProgram(m.p);gl.uniform1i(m.front,front);
          gl.uniform1f(m.age,age);gl.uniform1f(m.stop,stop);
        }
        use(plasma);
        gl.uniform1i(plasma.light,!hidden.has('light'));
        gl.uniform1i(plasma.plasma,!hidden.has(front?'front':'rear'));
        gl.drawArrays(gl.TRIANGLES,0,3);
        if(zero&&!hidden.has('wind')&&age>0&&age<.56&&age<stop){
          use(lift);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,226,8);
        }
        const windAge=zero?age-.28:age;
        if(!hidden.has('wind')&&windAge>0&&windAge<.56&&age<stop){
          use(wind);gl.uniform1f(wind.age,windAge);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,226,9);
        }
        if(!hidden.has('sparks')){
          use(sparks);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,30);
        }
      }
      return surface;
    };
  }
  let render;
  window.chargeFX={
    zero,hidden,events,renderer:zero?'WebGL 2 · 交叉起势、白焰外缘与横风':'WebGL 2 · 双层蓝焰、起势风带与上升微粒',
    draw(c,x,y,now,actor,start=begin,release=end){
      const age=now-start,stop=release-start;
      if(age<-.07||now>release+.39||stop<=0){actor();return;}
      render??=create();
      const frame=render(age,stop);
      c.drawImage(frame,0,0,W,H,x-W/2,y-floor,W,H);
      actor();
      c.drawImage(frame,W,0,W,H,x-W/2,y-floor,W,H);
    }
  };
})();
