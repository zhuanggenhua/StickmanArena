shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
void fragment(){ALBEDO=transported(COLOR.rgb*COLOR.a);ALPHA=COLOR.a;}
