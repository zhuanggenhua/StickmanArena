shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec4 team_color : source_color = vec4(0.15, 0.75, 1.0, 1.0);
uniform bool main_body = false;

void fragment() {
	float radius = length(UV - vec2(0.5));
	float outer = smoothstep(0.375, 0.385, radius) * (1.0 - smoothstep(0.475, 0.485, radius));
	float band = smoothstep(0.395, 0.405, radius) * (1.0 - smoothstep(0.455, 0.465, radius));
	float inner = main_body ? smoothstep(0.295, 0.305, radius) * (1.0 - smoothstep(0.345, 0.355, radius)) : 0.0;
	float inner_band = main_body ? smoothstep(0.308, 0.318, radius) * (1.0 - smoothstep(0.332, 0.342, radius)) : 0.0;
	ALBEDO = mix(vec3(0.04, 0.055, 0.075), team_color.rgb, max(band, inner_band));
	ALPHA = max(outer, inner) * 0.94;
}
