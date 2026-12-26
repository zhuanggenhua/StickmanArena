shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;

uniform sampler2D beam_art : source_color, filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float span = 500.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

vec4 paint(vec2 coordinate) {
	// The middle of the exported frame has no baked-in muzzle or terminal burst.
	return texture(beam_art, vec2(mix(0.212, 0.706, coordinate.x), mix(0.21, 0.77, coordinate.y)));
}

void fragment() {
	float x = UV.x * span;
	float extend = smoothstep(0.0, 0.16, progress);
	float spread = 0.43 + 0.57 * smoothstep(0.04, 0.23, progress);
	float retreat = 1.0 - smoothstep(0.66, 1.0, progress);
	float emission_width = mix(0.43, 1.0, smoothstep(0.0, 63.0, x));
	float y = (UV.y - 0.5) / max(spread * retreat * emission_width, 0.01) + 0.5;
	// Preserve the scale of the artist-authored ripples. Blend only at the tile boundary.
	float u = fract(x / 504.0);
	float seam = 0.068;
	vec4 visible_paint = paint(vec2(u * (1.0 - seam), y));
	vec4 repeated_paint = paint(vec2(1.0 - seam + u, y));
	vec4 texel = mix(repeated_paint, visible_paint, smoothstep(0.0, seam, u));
	float front = clamp((extend * (span + 26.0) - x) / 25.0, 0.0, 1.0);
	float caps = smoothstep(-5.0, 8.0, x) * (1.0 - smoothstep(span - 23.0, span, x));
	float vertical_mask = step(0.0, y) * step(y, 1.0);
	vec4 color = vec4(texel.rgb * tint.rgb, texel.a * retreat * front * caps * vertical_mask * tint.a);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
