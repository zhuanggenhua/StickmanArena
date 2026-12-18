shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}

float distance_at(vec2 uv,mat4 inv) {
	float z = textureLod(depth_map,uv,0.).r;
	// Compatibility uses OpenGL NDC. This works for the asymmetric fight frustum too.
	vec4 eye = inv * vec4(uv*2.-1.,mix(CLIP_SPACE_FAR,1.,z),1.);
	return -eye.z/eye.w;
}

void fragment() {
	vec2 d = 1./VIEWPORT_SIZE;
	float z = distance_at(SCREEN_UV,INV_PROJECTION_MATRIX);
	float near_z = min(min(distance_at(SCREEN_UV+d.xy*vec2(1.,0.),INV_PROJECTION_MATRIX),
	                       distance_at(SCREEN_UV-d.xy*vec2(1.,0.),INV_PROJECTION_MATRIX)),
	                   min(distance_at(SCREEN_UV+vec2(0.,d.y),INV_PROJECTION_MATRIX),
	                       distance_at(SCREEN_UV-vec2(0.,d.y),INV_PROJECTION_MATRIX)));
	float ink = smoothstep(.015,.07,(z-near_z)/max(.1,near_z));
	ALBEDO = vec3(.08,.036,.17);
	ALPHA = ink * mix(.65,.24,smoothstep(17.,40.,near_z));
}
