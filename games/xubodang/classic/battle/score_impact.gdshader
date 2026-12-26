shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "impact_shape.gdshaderinc"
void fragment() {
	vec4 ink = mark(UV);
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
