shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
// ninja-amaterasu.html / eye-field.js. Same pigment source, phase and crop.
// Keep the live battle visible around the opaque iris and under the red flare.
uniform sampler2D mark : source_color,filter_linear,repeat_disable;
uniform vec2 center;
uniform float pixel;
uniform float t;
uniform float facing;
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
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
   vec2 p=SCREEN_UV*VIEWPORT_SIZE;
   vec2 rel=(p-center)/pixel;
   rel.x*=facing;
   vec3 col=vec3(0.);
   float coverage=0.;
   float reveal=pulse(.54,.652,.828,.957);
   float start=pulse(.523,.596,.607,.774);
   col+=.36*start*(vec3(.53,.032,.014)*glow(rel,127.)+vec3(.94,.28,.19)*glow(rel,98.)+vec3(2.,1.7,1.5)*glow(rel,43.));
   // Cast #12: ink spreads under the mark before the volume erupts.
   vec2 pool=(rel-vec2(0.,91.))/vec2(136.,32.);
   float spread=pulse(.53,.75,.89,1.035);
   float rim=length(pool)+.72*(field(pool*vec2(4.,7.)+t)-.5)+.15*noise(pool*19.+t);
   float soot=.9*spread*(1.-smoothstep(.61*spread,spread+.1,rim));
   coverage=mix(coverage,1.,soot);
   col=mix(col,vec3(.014,.002,.005),soot);
   if(reveal>0.){
     float sizeEye=62.+15.*ramp(.54,.684)-7.*ramp(.81,.94);
     float rot=(t-.79)*4.5-1.13*(1.-ramp(.58,.75));
     vec2 q=mat2(vec2(cos(rot),-sin(rot)),vec2(sin(rot),cos(rot)))*rel/sizeEye;
     float grit=field(q*7.+t*3.)-.5;
     float radial=length(q)+grit*.045;
     float edge=1.-smoothstep(.946,1.035,radial);
     vec2 sampleAt=(vec2(329.5,149.5)+q*69.)/vec2(522,289);
     vec3 iris=texture(mark,sampleAt).rgb;
     float mask=reveal*edge*(1.-start);
     col+=vec3(.1,.001,.004)*reveal*exp(-abs(radial-.955)*13.);
     col=mix(col,iris,mask);
     coverage=mix(coverage,1.,mask);
   }

   ALBEDO=col;
   ALPHA=coverage;
}
