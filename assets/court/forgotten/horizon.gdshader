shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;

// The 040 release orbits past the original card edge. Extend its geometry
// symmetrically, retaining the exact world-to-UV mapping of the frontal shot.
void vertex() {
	VERTEX.xy *= 3.0;
	UV = (UV - 0.5) * 3.0 + 0.5;
}

// The outer portion of the card falls into the same haze as the distant bridges.
void fragment() {
	vec2 p = (UV - 0.5) * 1.6;
	// Keep the hood below the HUD and ease the outer vista into the camera's overscan.
	p.y -= 0.049;
	float side_mist = smoothstep(0.8, 1.35, abs(p.x));
	float edge = max(abs(p.x) - 0.31, 0.0);
	p.x = sign(p.x) * (min(abs(p.x), 0.31) + 0.18 * (1.0 - exp(-edge / 0.18)));
	vec3 image = texture(vista, p + 0.5).rgb;
	float rim = smoothstep(0.451, 0.50, abs(p.y));
	vec3 mist = mix(vec3(0.78, 0.82, 0.85), vec3(0.96, 0.93, 0.89), smoothstep(-0.37, 0.29, p.x));
	ALBEDO = mix(image, mist, max(rim, side_mist));
}
