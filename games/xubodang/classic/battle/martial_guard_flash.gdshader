shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform float age = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = age;
	float r = length(p);
	float a = atan(p.y, p.x + .00001);
	float aa = max(.008, fwidth(r) * .60);
	// Brief white core, then a separating wave with a brighter inner lip.
	float rise = smoothstep(0., .055, t);
	float fall = 1. - smoothstep(.085, .185, t);
	float centre = (.092 + .078 * rise) * fall;
	float white = (1. - smoothstep(centre - .066, centre + .068, r)) * fall;
	float halo = exp(-18.0 * r * r) * fall;
	float beams = pow(abs(cos(7.0 * a + .79 * sin(5.0 * a))), 12.);
	float hair = pow(abs(cos(15.0 * a - .44 * cos(7.0 * a))), 22.);
	float reach = .63 + .21 * sin(9.0 * a) + .13 * cos(4.0 * a);
	float rays = (beams + .34 * hair) * (1. - smoothstep(.15, reach, r)) * fall;
	float phase = smoothstep(.045, .34, t);
	float radius = .20 + .46 * phase;
	float d = abs(r - radius - .009 * sin(a * 13.0 + 11.0 * t));
	float width = (.046 - phase * .034) * (1. + .18 * sin(9. * a));
	float gaps = .45 + .35 * sin(7.0 * a + t * 6.) + .2 * sin(17.0 * a);
	float arc = smoothstep(0., .047, t) * (1. - smoothstep(.255, .38, t));
	arc *= smoothstep(-.27, -.08, gaps - phase * .64 - .39 * p.x);
	float lip = (1. - smoothstep(width - aa - .014, width + aa + .017, d)) * arc;
	float rim = exp(-d * 16.) * arc;
	float glow = max(halo, rim);
	vec3 blue = mix(vec3(.035, .20, .95), vec3(.14, .85, 1.), min(1., .68 * glow + rays));
	ALBEDO = mix(blue, vec3(.96, 1., 1.), clamp(white + .87 * lip + rays * .65, 0., 1.));
	// Limit the return rays across the defender's face on high blocks.
	float outward = .20 + .80 * smoothstep(-.42, .03, p.x);
	ALPHA = clamp(white + outward * (.84 * glow + 1.31 * rays + .81 * lip), 0., 1.);
}
