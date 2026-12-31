shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Both the live costume and the baked atlas are sampled from their actual frame.
uniform sampler2D pose : filter_linear, repeat_disable;
uniform vec4 frame;       // atlas origin and extent, normalized
uniform vec2 sole;        // actor origin, in frame UV
uniform vec2 uv_per_unit; // signed for horizontal facing
uniform float spread;     // stance half-width, in world units before actor scale
uniform float opacity = 1.0;
uniform vec2 ray = vec2(-.32, .61);
uniform vec3 ink : source_color = vec3(.03, .05, .12);
uniform bool courtyard;
varying vec2 ground;
varying vec2 projected;
varying vec2 world;

void vertex() {
	// The feet pivot with the fixed-Y sprite. The light stays in world space.
	vec2 right = normalize(INV_VIEW_MATRIX[0].xz);
	vec2 front = vec2(-right.y, right.x);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
	ground = vec2(dot(VERTEX.xz, right), dot(VERTEX.xz, front));
	float height = ground.y / dot(ray, front);
	projected = vec2(ground.x - dot(ray, right) * height, height);
}

uniform vec2 lift;
float mask(vec2 position) {
	float c = cos(lift.y), s = sin(lift.y);
	position = mat2(vec2(c,s),vec2(-s,c))*(position-vec2(0.,.61+lift.x))+vec2(0.,.61);
	vec2 uv = sole + position * uv_per_unit;
	// Never bleed a neighbouring cel through the penumbra.
	uv = clamp(uv, vec2(0.002), vec2(0.998));
	return texture(pose, frame.xy + frame.zw * uv).a;
}

void fragment() {
	// Inverse projection of the upright actor along the back-right key light.
	float height = projected.y;
	vec2 p = projected;
	float penumbra = 0.008 + (courtyard ? .038 : .041) * max(0.0, height);
	vec2 dx = vec2(penumbra, 0.0);
	vec2 dy = vec2(0.0, penumbra);
	float cast = mask(p) * .24 + .12 * (mask(p - dx) + mask(p + dx) + mask(p - dy) + mask(p + dy));
	cast += .07 * (mask(p+dx+dy) + mask(p+dx-dy) + mask(p-dx+dy) + mask(p-dx-dy));
	// Keep the cast apparent across the light shaft, fade towards the flanks.
	float lane = (world.x + .53 * world.y - 1.2) * .25;
	float beam = courtyard ? exp(-lane * lane) : .33;
	cast *= ((courtyard ? .52 : .43) + .21 * beam - .23 * smoothstep(.14, 2., height)) * smoothstep(-.01, .018, height);

	// Contact follows each planted foot, the banner ferrule and lifted steps.
	float contact = 0.0;
	if (abs(ground.y) < .24) {
		vec2 shoe = vec2(ground.x, .024);
		vec2 side = vec2(0.043, 0.0);
		float support = mask(shoe) * .46 + (mask(shoe - side) + mask(shoe + side)) * .27;
		float falloff = 1. - smoothstep(0., .24, abs(ground.y));
		contact = .88 * support * falloff * falloff;
	}
	float ambient = (courtyard ? .41 : .34) * (1.0 - smoothstep(.14, 1., length(ground / vec2(spread, .36))));
	ALBEDO = ink;
	ALPHA = opacity * (1.0 - (1.0 - cast) * (1.0 - contact) * (1.0 - ambient));
}
