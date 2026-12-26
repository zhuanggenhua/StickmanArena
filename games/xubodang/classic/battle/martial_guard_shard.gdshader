shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float age = 0.0;
void vertex() {
	float phase = clamp((age - .045) / .375, 0., 1.);
	VERTEX *= .27 + .91 * (1. - pow(1. - phase, 2.));
	VERTEX.y -= 9.0 * phase * phase;
}
void fragment() {
	float edge = abs(UV.x) + abs(UV.y);
	float fade = smoothstep(.075, .145, age) * (1. - smoothstep(.25, .42, age));
	ALBEDO = mix(vec3(.84, 1., 1.), vec3(.055, .35, 1.), smoothstep(.14, .63, edge));
	ALPHA = fade * (1. - smoothstep(.57, 1., edge));
}
