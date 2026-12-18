shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;

void fragment(){
	vec3 ink = texture(sheet, UV).rgb;
	// Do not brighten the field with the near-black compression floor.
	float light = max(max(ink.r,ink.g),ink.b);
	ALBEDO = ink;
	ALPHA = smoothstep(0.022,0.085,light);
}
