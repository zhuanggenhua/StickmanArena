shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;

// Keep the warm edge visible where the flash overlaps a white head.
// Use the generated alpha silhouette (maximum channel on a black plate).
void fragment(){
	vec3 ink = texture(sheet,UV).rgb;
	vec2 d = 1.35 * fwidth(UV);
	float contour = max(max(texture(sheet,UV+vec2(d.x,0.)).r,texture(sheet,UV-vec2(d.x,0.)).r),
		max(texture(sheet,UV+vec2(0.,d.y)).r,texture(sheet,UV-vec2(0.,d.y)).r));
	float body = smoothstep(0.13,0.81,ink.r);
	ALBEDO = mix(vec3(1.0,0.50,0.035),ink/max(ink.r,0.001),body);
	ALPHA = max(body,0.92*smoothstep(0.1,0.72,contour));
}
