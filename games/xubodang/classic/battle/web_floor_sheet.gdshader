shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D atlas : filter_linear,repeat_disable;
uniform vec4 cell=vec4(0,0,1,1);
uniform float opacity=1.0;
uniform float floor_y=0.0;
varying float world_y;
void vertex(){world_y=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;}
void fragment(){
 if(world_y<floor_y)discard;
 vec4 ink=texture(atlas,cell.xy+vec2(UV.x,1.-UV.y)*cell.zw);
 float alpha=ink.a*opacity;
 ALBEDO=transported(ink.rgb*alpha);ALPHA=alpha;
}
