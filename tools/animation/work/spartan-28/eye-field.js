// Full stage post pass. Source texture is the supplied 522x289 still, never the stage.
function eyeField(source){
 const surface=document.createElement('canvas');
 surface.width=960;surface.height=400;
 const gl=surface.getContext('webgl2',{alpha:false,antialias:false});
 if(!gl)throw Error('天照需要 WebGL 2');
 const program=gl.createProgram();
 function compile(type,text,dest=program){
   const shader=gl.createShader(type);gl.shaderSource(shader,'#version 300 es\n'+text);
   gl.compileShader(shader);
   if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader));
   gl.attachShader(dest,shader);
 }
 compile(gl.VERTEX_SHADER,`
 void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(p*2.-1.,0,1);}`);
 compile(gl.FRAGMENT_SHADER,`
 precision highp float;
 uniform sampler2D scene,mark;
 uniform vec2 floorAt,temple;
 uniform float t;
 uniform bool revised;
 uniform bool deep;
 uniform bool localLight,plume;
 out vec4 result;
 float hash(vec2 p){vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));a+=dot(a,a.yzx+19.19);return fract((a.x+a.y)*a.z);}
 float noise(vec2 p){
   vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
   return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
 }
 float field(vec2 p){return .54*noise(p)+.27*noise(p*2.17)+.13*noise(p*4.53)+.06*noise(p*9.21);}
 float ramp(float a,float b){return smoothstep(a,b,t);}
 float pulse(float a,float b,float c,float d){return ramp(a,b)*(1.-ramp(c,d));}
 float glow(vec2 p,float radius){return exp(-dot(p,p)/(radius*radius));}
 void main(){
   vec2 size=vec2(960,400),p=vec2(gl_FragCoord.x,400.-gl_FragCoord.y);
   vec2 delta=p-floorAt,rel=delta+vec2(0,100.);
   float start=pulse(.523,.596,.607,.774),blast=pulse(1.055,1.16,1.205,1.375);
   float reveal=pulse(.54,.652,.828,.957);
   float d=length(rel);
   vec2 warp=rel/(d+1.)*(start*12.+blast*19.)*sin(d*.041-t*29.)*exp(-d/320.);
   vec2 uv=(p+warp)/size,split=vec2(4.*blast,0)/size;
   vec3 col=vec3(texture(scene,uv-split).r,texture(scene,uv).g,texture(scene,uv+split).b);
   float darkness=1.-smoothstep(.05,.32,max(col.g,col.b)+.22*col.r);
   float ink=pulse(.512,.735,2.82,3.53);
   if(!localLight)col*=1.-.24*ink;
   if(plume){
     float hot=pulse(.85,1.13,2.32,2.94);
     col+=vec3(.20,0.,.006)*hot*glow(vec2(delta.x+36.,delta.y*.18),102.)*(1.-darkness);
   }
   if(ink>0. && abs(delta.y)<80.){
     vec2 r=delta/vec2(171.,48.);
     float v=field(r*vec2(4.,7.)+vec2(t*.38,-t*.7));
     float edge=length(r)+.78*(v-.5)+.16*noise(r*19.+t);
     float spread=1.-smoothstep(.75*ink,ink+.11,edge);
     col*=1.-.62*ink*(1.-smoothstep(.55,1.42,edge));
     float pool=spread*ink*(1.-smoothstep(6.,42.,-delta.y)*.64);
     col=mix(col,vec3(.024,.008,.021)+vec3(.11,0.,.014)*v,clamp(pool*1.16,0.,1.));
   }
   float flare=pulse(.491,.589,.83,1.04);
   if(!localLight)col*=1.-.18*flare;
   vec2 eye=p-temple;
   col+=flare*vec3(1.,.045,.019)*(glow(eye,15.)*.88+glow(eye*vec2(.34,2.6),10.)*.73);
   col+=flare*vec3(1.,.62,.34)*glow(eye,3.4)*2.;
   if(reveal>0.){
     float sizeEye=73.+18.*ramp(.54,.684)-7.*ramp(.81,.94);
     float rot=(t-.79)*4.5-1.13*(1.-ramp(.58,.75));
     vec2 q=mat2(cos(rot),-sin(rot),sin(rot),cos(rot))*rel/sizeEye;
     float grit=field(q*7.+t*3.)-.5;
     float radial=length(q)+grit*.078;
     float edge=1.-smoothstep(.946,1.035,radial);
     vec2 sampleAt=(vec2(329.5,149.5)+q*69.)/vec2(522,289);
     vec3 iris=texture(mark,sampleAt).rgb;
     float density=smoothstep(.054,.69,iris.r-.48*iris.g);
     vec3 pigment=mix(vec3(.035,.009,.023),vec3(.79,.018,.041),density);
     col+=vec3(.67,.003,.014)*reveal*exp(-abs(radial-.955)*5.);
     col=mix(col,pigment,reveal*edge);
   }
   col+=start*(vec3(.53,.032,.014)+vec3(.94,.28,.19)*glow(rel,245.)+vec3(2.,1.7,1.5)*glow(rel,63.));
   float rise=revised?pulse(.94,1.12,2.22,3.02):pulse(.94,1.12,2.35,2.99);
   if(revised){
     float fill=pulse(.90,1.16,2.42,3.38);
     vec2 curl=delta*vec2(.048,.024)+vec2(.5*t,2.8*t);
     float f=field(curl+field(curl*1.9));
     float fog=fill*glow(delta*vec2(1.,2.2),147.)*smoothstep(.17,.57,f)*(1.-smoothstep(14.,47.,delta.y));
     col=mix(col,vec3(.027,.006,.014),fog*(plume?.39:.81));
     darkness=max(darkness,fog);
     if(!localLight)col*=1.-.24*pulse(1.24,1.41,2.6,3.23);
     col+=vec3(.18,.002,.006)*pulse(1.25,1.42,1.43,1.78)*glow(rel,187.);
   }
   if(!plume && rise>0. && delta.y<35. && abs(delta.x)<165.){
     vec2 flow=delta*vec2(.047,.011)+vec2(.2*t,3.8*t);
     float swirl=field(flow);
     float width=rise*(68.+32.*glow(delta,109.)+38.*(swirl-.5));
     if(revised)width*=1.-.42*ramp(2.34,2.72);
     float core=(1.-smoothstep(width*.42,width+8.,abs(delta.x+rise*16.*sin(flow.y*2.))))*
       (1.-smoothstep(0.,35.,delta.y))*min(1.,rise*2.)*smoothstep(0.,.21,t-.94+delta.y*.00051);
     vec3 smoke=vec3(.028,.005,.018)+vec3(.25,.004,.007)*smoothstep(.34,.75,swirl);
     if(revised){
       float c=field(flow*vec2(1.7,1.)+swirl+vec2(0.,t*4.));
       smoke+=vec3(.28,0.,.012)*smoothstep(.46,.81,c);
       core*=smoothstep(.17,.35,c);
       core=max(core,pulse(2.26,2.55,2.78,2.98)*glow(vec2(delta.x+12.*(swirl-.5),0.),12.)*
         (1.-smoothstep(0.,26.,delta.y))*smoothstep(.22,.54,c));
     }
     col=mix(col,smoke,core*(1.-(revised?.78:.91)*darkness));
     darkness=max(darkness,core);
   }
   if(deep && t>1.08 && t<3.48 && abs(delta.x)<190. && delta.y<41. && delta.y> -184.){
     // Two independently advected octaves: broad standing plumes and detached tips.
     float hold=pulse(1.08,1.46,2.88,3.48);
     vec2 flow=delta*vec2(.038,.016)+vec2(0.,t*2.4);
     float eddy=field(flow*1.31+vec2(t,0.));
     float curl=field(flow+vec2(eddy*1.35,.3*sin(flow.x)))+.32*(field(flow*3.3)-.5);
     float fuel=(1.-smoothstep(83.,168.,abs(delta.x)))*(1.-smoothstep(6.,39.,delta.y));
     float height=clamp(-delta.y/139.,0.,1.);
     float breakup=curl+.43*fuel*hold-.72*height-.48*(1.-hold);
     float charred=smoothstep(.40,.52,breakup)*fuel*hold*(1.-smoothstep(.66,1.,height));
     vec3 ember=mix(vec3(.013,.004,.011),vec3(.26,.003,.014),smoothstep(.54,.82,eddy)*height);
     col=mix(col,ember,charred*(plume?.62:1.));
     darkness=max(darkness,charred);
   }
   float silhouette=darkness*glow(rel*vec2(1.,.28),175.);
   col+=blast*(vec3(.19,.10,.13)+vec3(.78,.61,.57)*glow(rel,290.))*(1.-.89*silhouette);
   result=vec4(col,1.);
 }`);
 gl.linkProgram(program);
 if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));
 gl.useProgram(program);
 const uniform=k=>gl.getUniformLocation(program,k);
 for(const [unit,name] of ['scene','mark'].entries()){
   gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
   for(const a of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,a,gl.CLAMP_TO_EDGE);
   for(const a of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,a,gl.LINEAR);
   gl.uniform1i(uniform(name),unit);
 }
 gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,source);
 const time=uniform('t'),pos=uniform('floorAt'),face=uniform('temple');
 const revision=uniform('revised'),detail=uniform('deep');
 const localLight=uniform('localLight');
 // Swept ribbon strips and particle billboards. Absolute time keeps scrubbing deterministic.
 const tails=gl.createProgram();
 compile(gl.VERTEX_SHADER,`
 uniform float clock;
 uniform bool tendrils;
 uniform vec2 base;
 out vec2 uv;
 out float weight;
 flat out float id;
 float rand(float x){return fract(sin(x*12.013+4.13)*3123.41);}
 void main(){
   id=float(gl_InstanceID);
   float k=float(gl_VertexID/2),side=float(gl_VertexID%2)*2.-1.;
   float t=clock,seed=rand(id),h=k/80.;
   vec2 xy;
   if(id<3.){
     float rate=(id==2.?-1.:1.);
     float phase=rate*(t*4.9+h*5.5)+id*.16-1.62;
     float span=114.+15.*id+10.*sin(h*6.+t*2.);
     float radius=span*(.75+.25*sin(h*3.14));
     float width=(id==0.?5.8:1.7)*sin(h*3.14159);
     if(tendrils){
       radius+=sin(h*13.+t*5.)*5.+sin(h*27.-t*8.)*2.;
       width*=.82+.26*sin(h*24.+t*7.)+.16*cos(h*49.-t*6.);
     }
     xy=vec2(radius*cos(phase),-h*329.-22.+sin(phase)*26.-(t-2.5)*43.);
     xy+=normalize(vec2(329.,-rate*radius*5.5*sin(phase)))*side*width;
     weight=smoothstep(1.23,1.45,t)*(1.-smoothstep(2.76,3.05,t))*smoothstep(-.35,.35,sin(phase)+.32);
     weight*=id==2.?.45:1.;
     uv=vec2(side,h);
   }else{
     float span=.44+.67*seed;
     float life=fract((t-1.1)/span+rand(id+6.));
     float x=(rand(id+37.)-.5)*287.;
     float speed=rand(id+80.);
     float size=(1.+8.*pow(rand(id+49.),2.))*sin(life*3.14159);
     float travel=life*(78.+231.*speed);
     xy=vec2(x+sin(life*5.+id)*34.,-travel+8.);
     uv=vec2(side,k*2.-1.);
     xy+=size*vec2(.67*uv.x+1.05*uv.y*sin(id+life*6.),uv.y*(1.32+seed*1.55));
     weight=smoothstep(1.01,1.38,t)*(1.-smoothstep(2.76,3.32,t));
   }
   gl_Position=vec4((base+xy)/vec2(480.,-200.)+vec2(-1.,1.),0,1);
 }`,tails);
 compile(gl.FRAGMENT_SHADER,`
 precision highp float;
 in vec2 uv;
 in float weight;
 flat in float id;
 out vec4 color;
 void main(){
   float rag=.16*sin(uv.y*7.+id)+.24*sin(uv.x*4.+uv.y*3.+id);
   float d=id<3.?abs(uv.x)+.09*sin(uv.y*119.):length(uv)+rag;
   float alpha=weight*(1.-smoothstep(.57,1.,d));
   color=vec4(vec3(.017,.003,.01)+vec3(.085,0.,0.)*max(0.,rag*3.),alpha);
 }`,tails);
 gl.linkProgram(tails);
 if(!gl.getProgramParameter(tails,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(tails));
 const clock=gl.getUniformLocation(tails,'clock'),base=gl.getUniformLocation(tails,'base');
 const tendrils=gl.getUniformLocation(tails,'tendrils');
 return (ctx,t,point,hand,version)=>{
   gl.useProgram(program);gl.uniform1i(uniform('plume'),version==='v7'?1:0);
   const deep=['v2','v3','v4','v7'].includes(version),rev=deep||version==='rev';
   if(t<.49||t>3.53)return;
   gl.useProgram(program);gl.uniform1i(revision,rev?1:0);
   gl.uniform1i(detail,deep?1:0);
   gl.uniform1i(localLight,version==='v3'||version==='v4'||version==='v7'?1:0);
   gl.activeTexture(gl.TEXTURE0);
   gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,ctx.canvas);
   gl.uniform1f(time,t);gl.uniform2f(pos,point.x,point.ground);gl.uniform2fv(face,hand);
   gl.drawArrays(gl.TRIANGLES,0,3);
   if(rev&&t>1.01&&t<3.32){
     gl.useProgram(tails);gl.uniform1f(clock,t);gl.uniform2f(base,point.x,point.ground);
     gl.uniform1i(tendrils,deep?1:0);
     gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);
     gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,162,3);
     gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,43);
     gl.disable(gl.BLEND);
   }
   ctx.drawImage(surface,0,0);
 };
}
