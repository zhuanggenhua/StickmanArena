shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D steel : filter_linear_mipmap,repeat_disable;
uniform bool ground_pass=false;
uniform float world_lift=0.0;
varying vec2 uv;
varying vec4 v;
void vertex(){
 uv=UV;v=CUSTOM0;
 float z=ground_pass?(VERTEX.y-314.0)/0.265:v.x;
 float k=1.0+z*0.00062;
 float h=(314.0-VERTEX.y+z*0.265)/k;
 VERTEX=vec3(490.0+(VERTEX.x-490.0)/k,ground_pass?314.0+world_lift-0.3:314.0-h,z);
}
void fragment(){
      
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
      a=clamp(a,0.,1.);ALBEDO=transported(min(c,vec3(1.))*a);ALPHA=a;
    }