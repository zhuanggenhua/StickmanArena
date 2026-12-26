// Exact stage geometry/actor alpha supplies depth; its color is the live court.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_opaque;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D stage : filter_linear,repeat_disable;
uniform sampler2D silhouette : filter_linear,repeat_disable;
uniform bool use_mask=false;
uniform bool background=false;
uniform vec3 light_multiplier=vec3(1.0);
uniform vec3 scene_boost=vec3(1.0);
void vertex(){
 POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.0);
 if(background)POSITION=vec4(VERTEX.xy,CLIP_SPACE_FAR+0.000001,1.0);
}
void fragment(){
 if(use_mask&&texture(silhouette,UV).a<0.38)discard;
 ALBEDO=transported(texture(stage,SCREEN_UV).rgb*light_multiplier*scene_boost);
}
