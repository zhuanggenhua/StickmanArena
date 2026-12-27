// Generated from ninja-amaterasu.html V7 by tools/rig/bake_amaterasu.py
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 floorAt;
uniform bool paired;
uniform float midpoint;
uniform float t;
uniform float pixel;
uniform float facing;
const bool localLight=true;
const bool plume=true;
const bool revised=true;
const bool deep=true;
float hash(vec2 p){vec3 a=fract(p.xyx*vec3(.1031,.11369,.13787));a+=dot(a,a.yzx+19.19);return fract((a.x+a.y)*a.z);}
 float noise(vec2 p){
   vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
   return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
 }
 float field(vec2 p){return .54*noise(p)+.27*noise(p*2.17)+.13*noise(p*4.53)+.06*noise(p*9.21);}
 float ramp(float a,float b){return smoothstep(a,b,t);}
 float pulse(float a,float b,float c,float d){return ramp(a,b)*(1.-ramp(c,d));}
 float glow(vec2 p,float radius){return exp(-dot(p,p)/(radius*radius));}

void fragment(){
   if(paired && (FRAGCOORD.x-midpoint)*facing<0.)discard;
   vec2 delta=(FRAGCOORD.xy-floorAt)/pixel,rel=delta+vec2(0,100.);
   delta.x*=facing;
float start=pulse(.523,.596,.607,.774),blast=pulse(1.055,1.16,1.205,1.375);
   float reveal=pulse(.54,.652,.828,.957);
   float d=length(rel);
   vec2 warp=rel/(d+1.)*(start*12.+blast*19.)*sin(d*.041-t*29.)*exp(-d/320.);

   vec2 uv=SCREEN_UV+warp*pixel*SCREEN_PIXEL_SIZE,split=vec2(4.*blast*pixel,0)*SCREEN_PIXEL_SIZE;
vec3 col=vec3(texture(scene,uv-split).r,texture(scene,uv).g,texture(scene,uv+split).b);
   float darkness=1.-smoothstep(.05,.32,max(col.g,col.b)+.22*col.r);
   float ink=pulse(.512,.735,2.82,3.53);
   if(!localLight)col*=1.-.24*ink;
   if(plume){
     float hot=pulse(.85,1.13,2.32,2.94);
     col+=vec3(.20,0.,.006)*hot*glow(vec2(delta.x+36.,delta.y*.18),102.)*(1.-darkness);
   }

   float irisRadius=62.+15.*ramp(.54,.684)-7.*ramp(.81,.94);
   float unmasked=1.-reveal*(1.-smoothstep(irisRadius-1.,irisRadius+3.,length(delta+vec2(0.,91.))));
   if(ink>0. && abs(delta.y)<80.){
     ink*=unmasked;
     vec2 r=delta/vec2(171.,48.);
     float v=field(r*vec2(4.,7.)+vec2(t*.38,-t*.7));
     float edge=length(r)+.78*(v-.5)+.16*noise(r*19.+t);
     float spread=1.-smoothstep(.75*ink,ink+.11,edge);
     col*=1.-.62*ink*(1.-smoothstep(.55,1.42,edge));
     float pool=spread*ink*(1.-smoothstep(6.,42.,-delta.y)*.64);
     col=mix(col,vec3(.024,.008,.021)+vec3(.11,0.,.014)*v,clamp(pool*1.16,0.,1.));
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

   COLOR=vec4(col,1.);
}
