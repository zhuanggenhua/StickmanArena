shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D atlas : filter_linear,repeat_disable;
uniform vec4 cell=vec4(0,0,1,1);
uniform float opacity=1.0;
void fragment(){
 vec4 ink=texture(atlas,cell.xy+vec2(UV.x,1.-UV.y)*cell.zw);
 float alpha=ink.a*opacity;
 ALBEDO=transported(ink.rgb*alpha);ALPHA=alpha;
}
