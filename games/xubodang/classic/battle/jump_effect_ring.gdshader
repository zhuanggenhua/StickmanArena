// AIR 17100. Inverse ground projection and edge filtering from martial-jump/landing.js.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D cel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 pivot;

float coverage(ivec2 p, ivec2 size) {
	if (any(lessThan(p, ivec2(0))) || any(greaterThanEqual(p, size))) return 0.;
	return texelFetch(cel, p, 0).a;
}

void vertex() {
	ivec2 size = textureSize(cel, 0);
	ivec2 p = ivec2(round(UV * vec2(size)));
	float a = .25 * (coverage(p, size) + coverage(p - ivec2(1), size)
		+ coverage(p - ivec2(1, 0), size) + coverage(p - ivec2(0, 1), size));
	float lift = 3. * a * (1. - a);
	float v = float(p.y) - pivot.y;
	float s = .238, c = sqrt(1. - s * s), k = .0025;
	float z = (v * (1. - k * lift * s / c) + lift * c) / (s + k * v);
	float scale = 1. - k * (z + lift * s / c);
	VERTEX = vec3(9. + (float(p.x) - pivot.x - 9.) * scale, lift, z);
}

void fragment() {
	vec2 d = .44 / vec2(textureSize(cel, 0));
	vec4 ink = .36 * texture(cel, UV)
		+ .16 * (texture(cel, UV + d) + texture(cel, UV - d)
			+ texture(cel, UV + vec2(-d.x, d.y)) + texture(cel, UV + vec2(d.x, -d.y)));
	vec4 soft = texture(cel, UV, 1.65);
	float glow = .17 * smoothstep(.55, .93, soft.g / max(soft.a, .001)) * soft.a * (1. - ink.a);
	float alpha = ink.a + glow;
	if (alpha < .001) discard;
	ALBEDO = (ink.rgb + vec3(1., .91, .79) * glow) / alpha;
	ALPHA = alpha;
}
