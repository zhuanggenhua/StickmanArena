shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform float amount;
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float rim=length(max(q-vec2(.46,.54),vec2(0.)));
	ALBEDO=vec3(.042,.022,.08);
	ALPHA=.60*amount*(1.-smoothstep(.04,.46,rim));
}
