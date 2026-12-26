shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 world_to_source;
uniform float impact_age;
varying vec3 point;
void vertex(){point=(world_to_source*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}

    vec3 spiritGroundImpulse(vec2 q,float age){float d=length(q);
      float flash=smoothstep(0.,.016,age)*(1.-smoothstep(.09,.33,age));
      return vec3(.65,.28,.06)*exp(-d*d/160000.)*flash;}
    vec3 spiritImpactFlash(vec3 q,float age,float strength){return vec3(0.);}
  
void fragment(){
 vec2 offset=vec2(508.0277383512434-point.x,122.34128845783172-point.z);
 ALBEDO=transported(spiritGroundImpulse(offset,impact_age)*0.70);ALPHA=1.0;
}
