shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"

uniform mat4 source_transform;
varying vec3 interpolated_field;

      
      
      
      
      vec4 source_vertex(vec3 point,vec3 profile,int source_vertex_id,int source_instance_id,out vec3 field){vec4 clip_result=vec4(0.0);field=profile;clip_result=source_transform*vec4(point,1.);return clip_result;}

      
      
      
      vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
        float core=exp(-5.8*interpolated_field.y*interpolated_field.y);
        float tail=smoothstep(0.,.31,interpolated_field.x);
        float amount=interpolated_field.z*tail*(1.-smoothstep(.72,1.,abs(interpolated_field.y)));
        pixel_result=vec4(mix(vec3(.14,.82,1.18),vec3(1.05,1.46,1.58),core*interpolated_field.x)*amount,amount);
      return pixel_result;}
void vertex(){
vec3 local_field;
vec4 point=source_vertex(CUSTOM0.xyz,CUSTOM1.xyz,int(UV.x),int(UV.y),local_field);
interpolated_field=local_field;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb/max(light.a,0.000001));ALPHA=light.a;}
