shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D shape : filter_linear,repeat_disable;
uniform float opacity=0.0;
void fragment(){float alpha=texture(shape,UV).a*opacity;ALBEDO=transported(vec3(alpha));ALPHA=alpha;}
