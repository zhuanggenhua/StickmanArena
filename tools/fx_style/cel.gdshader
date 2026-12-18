shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Offline, one isolated animation cell per draw. Output straight alpha.
// Sample texel centres in premultiplied colour to avoid dark underpainting.
uniform float radius = 0.92;
uniform float bands = 0.44;
uniform float edge = 0.56;
uniform float glow = 0.08;

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE - 0.5;
	vec2 base = floor(p + 0.5);
	vec4 sum = vec4(0.0);
	float weight = 0.0;
	float broad = 0.0;
	float peak = 0.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 xy = base + vec2(float(i),float(j));
			vec2 d = xy - p;
			float r = dot(d,d);
			float w = exp(-r / radius);
			vec2 uv = (xy + 0.5) * TEXTURE_PIXEL_SIZE;
			vec4 c = texture(TEXTURE,uv);
			if (any(lessThan(uv,vec2(0.0))) || any(greaterThan(uv,vec2(1.0)))) {
				c.a = 0.0;
			}
			sum += vec4(c.rgb * c.a, c.a) * w;
			weight += w;
			broad += c.a * exp(-r * 0.34);
			peak = max(peak, c.a * exp(-r * 0.63));
		}
	}
	vec3 paint = sum.rgb / max(sum.a,0.00001);
	float a = sum.a / weight;
	// Preserve isolated fragments and fine rays as round tapered strokes.
	// Stabilise one-pixel diagonals without clipping the original halo.
	float core = smoothstep(0.24,0.54,a);
	float line = max(a,peak * 0.52);
	float opacity = mix(a,max(core,smoothstep(0.28,0.51,line)),edge);
	opacity = max(opacity, a * 0.85);
	opacity = max(opacity,glow * broad * 0.12);
	// Light, midtone and shadow are separated on the same luminance curve
	// across the full clip, including dim frames.
	float l = dot(paint,vec3(0.299,0.587,0.114));
	float tone = 0.16 + 0.26*smoothstep(0.21,0.29,l)
		+ 0.26*smoothstep(0.46,0.55,l) + 0.32*smoothstep(0.77,0.86,l);
	vec3 cel = mix(vec3(l),paint,1.22) * (tone / max(0.14,l));
	cel = mix(cel,vec3(1.0),0.22*smoothstep(0.85,0.98,l));
	vec3 ink = mix(paint,cel,bands);
	ink *= 1.0 - 0.25 * edge * (1.0 - smoothstep(0.15,0.56,line));
	COLOR = vec4(clamp(ink,0.0,1.0),clamp(opacity,0.0,1.0));
}
