shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform vec3 socket;
uniform float radius;
uniform int cell;
uniform sampler2D sequence : filter_linear,repeat_disable;
void vertex(){
	VERTEX=socket+vec3((UV*vec2(480.,400.)-vec2(319.,200.))/1.5,-radius-5.);
}
void fragment(){
	vec2 tile=vec2(float(cell%6),float(cell/6));
	vec4 bead=texture(sequence,(tile+UV)/6.);
	if(bead.a<.005)discard;
	ALBEDO=transported(bead.rgb*bead.a);
	ALPHA=bead.a;
}
