shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
#define ANIME_SPIRIT
uniform mat4 source_transform;
uniform float age;
uniform vec3 eye;
uniform float groundFront;
varying vec2 interpolated_uv;



    
    vec4 source_vertex(vec2 point,int source_vertex_id,int source_instance_id,out vec2 uv){vec4 clip_result=vec4(0.0);uv=point;clip_result=source_transform*vec4(point.x,.011,point.y,1.);return clip_result;}



    float f_hash(float n){return fract(sin(n*32.127+9.71)*17489.27);}
    float f_n1(float x,float id){float f=fract(x);return mix(f_hash(floor(x)+id),f_hash(floor(x)+id+1.),f*f*(3.-2.*f));}
  
    vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
      float growth=smoothstep(.03,.57,age),tail=smoothstep(.72,1.42,age);
      float r=length(interpolated_uv*vec2(.98,1.02)),a=atan(interpolated_uv.y,interpolated_uv.x);
      float winding=sin(a*3.-age*4.12)+.45*sin(a*7.+r*9.+age*3.);
      float fog=exp(-r*r/(.15+1.56*growth))*(.66+.34*sin(winding+r*7.-age*11.));
      float band=r*6.-growth*4.-age*3.+winding*.54;
      float caustic=exp(-7.*abs(sin(band)))*exp(-pow((r-(.26+1.12*growth-.35*tail))/.68,2.));
      #ifdef ANIME_SPIRIT
      caustic=exp(-pow((r-1.8*growth)/(.26+.31*growth),2.))*.57;
      tail=smoothstep(.57,1.06,age);
      #endif
      float light=(.24*fog+.42*caustic)*smoothstep(.012,.38,age)*(1.-tail)*(1.-smoothstep(groundFront-.09,groundFront,interpolated_uv.y));
      pixel_result=vec4(mix(vec3(.04,.52,.78),vec3(.38,.86,1.),caustic)*light,light);
    return pixel_result;}
void vertex(){
vec2 local_uv;
vec4 point=source_vertex(CUSTOM0.xy,int(UV.x),int(UV.y),local_uv);
interpolated_uv=local_uv;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
