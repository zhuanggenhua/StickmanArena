shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D pose : source_color, filter_linear, repeat_disable;
uniform vec4 frame;
uniform vec2 uv_per_unit;
uniform vec3 sky : source_color = vec3(.75, .84, .92);
uniform vec3 key : source_color = vec3(1., .94, .75);
uniform vec2 ray = vec2(-.32, .61);
uniform float aim_side;
uniform bool arena;
uniform bool courtyard;
uniform vec4 head_uv; // white disc centre and radius in the current frame
uniform vec4 impact; // world position and remaining intensity
uniform vec3 impact_tint : source_color = vec3(1.);
varying vec3 world;
varying vec2 light_uv;
varying float air;
uniform vec2 lift;

void vertex() {
	// Sprite3D provides the current UVs, facing and opacity. Keep its fixed-Y
	// rotation and actor scale when replacing the built-in sprite material.
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0., INV_VIEW_MATRIX[0].z));
	vec2 delta = VERTEX.xy-vec2(0.,.61);
	float c = cos(lift.y), s = sin(lift.y);
	VERTEX.xy = mat2(vec2(c,-s),vec2(s,c))*delta+vec2(0.,.61+lift.x);
	VERTEX = right * VERTEX.x + vec3(0., VERTEX.y, 0.);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	light_uv = normalize(vec2(-dot(ray, right.xz), .55)) * uv_per_unit * frame.zw;
	// Fog belongs to the rear rank. Fade it as the camera moves in for a cut.
	air = smoothstep(28., 33., distance(CAMERA_POSITION_WORLD,world));
}

float coverage(vec2 uv, float offset) {
	vec2 point = clamp(uv + light_uv * offset, frame.xy, frame.xy + frame.zw);
	return texture(pose, point).a;
}

void fragment() {
	// The animated viewport has no mip chain. Integrate four subpixels
	// when shrinking a pose to keep thin outlines stable in the wide shot.
	vec2 dx = dFdx(UV)*.25;
	vec2 dy = dFdy(UV)*.25;
	vec4 paint = (texture(pose,UV-dx-dy)+texture(pose,UV+dx-dy)
		+texture(pose,UV-dx+dy)+texture(pose,UV+dx+dy))*.25*COLOR;
	vec3 aura = aim_side>0. ? vec3(1.,.78,.30) : vec3(1.,.19,.062);
	if (abs(aim_side)>.5) {
		float edge = 0.;
		for(int i=0; i<8; i++){
			float a = float(i)*.78539816;
			vec2 delta = (dx*cos(a)+dy*sin(a))*4.4;
			edge = max(edge,texture(pose,clamp(UV+delta,frame.xy,frame.xy+frame.zw)).a);
		}
		paint.rgb = mix(aura,paint.rgb,paint.a);
		paint.a = max(paint.a,edge);
	}
	if (paint.a < .002) discard;
	// Match the moving actor to the same band of sunlight on the stone.
	float lane = (world.x + .53 * world.z - 1.2) * .25;
	float beam = arena ? 1. : exp(-lane * lane);
	float high = smoothstep(.03, 1.65, world.y);
	float up = coverage(UV, .014);
	float down = coverage(UV, -.014);
	// Keep the narrow warm edge directional. A separate sky bounce lights
	// the shadow side without bleaching thin limbs or the cores of weapons.
	float rim = (1. - up) * (.22 + .78 * down);
	float soft = (1. - coverage(UV, .034)) * coverage(UV, -.034);
	float bounce = (1. - down) * up;
	float heel = smoothstep(0., .18, world.y);
	vec3 fill = mix(sky, vec3(1.), .23) * (.82 + .11 * high) + key * (.08 + .09 * beam);
	vec3 c = paint.rgb * fill;
	c += sky * (.025 + .022 * high) * (1. - paint.rgb);
	if (courtyard) {
		// Cool sky on the back and reflected sand-gold from the lit paving.
		float lane_light = beam * (.6 + .4 * high);
		c *= mix(vec3(.92,.97,1.04),vec3(1.03,1.,.91),lane_light) * (.92+.08*high);
		c += key * lane_light * (.065 * paint.rgb + .035);
		c += sky * (.09 * bounce + .04 * high) * (1. - paint.rgb);
		c += key * (rim * (.37 + .27 * beam) + soft * (.09 + .11 * beam)) * (.48 + .52 * high);
		// Shade the round white face under its own band / helmet. Dark line,
		// clothing and cut-out pixels retain their existing outlines.
		vec2 face = ((UV-frame.xy) / frame.zw - head_uv.xy) / max(head_uv.zw,vec2(.0001));
		face *= sign(uv_per_unit);
		float r2 = dot(face,face);
		float exposed = smoothstep(.68,.96,min(paint.g,paint.r)) * (1. - smoothstep(.93,1.,r2));
		float facing = dot(face, normalize(light_uv / frame.zw * sign(uv_per_unit)));
		// A backlight grazes the upper arc. Keep the centre in softer skylight.
		float sun = .79 * facing - .61 * sqrt(max(0.,1.-r2));
		float crown = smoothstep(-.56, .53, sun);
		vec3 ceramic = c * (.93 + .09 * crown) + key * (.24 + .09 * beam) * crown;
		c = mix(c, ceramic, exposed);
		c = mix(c, sky * vec3(.52,.69,.78), .21 * air);
		// Light reflected from the paving restores the costume colours.
		// Preserve dark ink, the head rim and the tint of transparent clones.
		float pigment = max(max(paint.r,paint.g),paint.b);
		vec3 daylight = paint.rgb * (1. + .08 * (1. - exposed));
		c = mix(c,daylight,.66*smoothstep(.08,.48,pigment));
		c += paint.rgb * exposed * (.066 + .035*crown);
	} else {
		c += key * (rim * (.34 + .22 * beam) + soft * .09) * (.62 + .38 * high);
	}
	// The world-space contact illuminates both fighters even as they recoil.
	float falloff = 1. - smoothstep(.035, .86, distance(world, impact.xyz));
	c += impact_tint * impact.w * falloff * falloff * (.4 + .26 * (rim + bounce));
	if(lift.x>.25){
		float edge = 1.-min(coverage(UV,.018),coverage(UV,-.018));
		c += vec3(.4,.71,.87)*edge*smoothstep(.25,.97,lift.x);
	}
	if(abs(aim_side)>.5){
		float edge = 1.-min(coverage(UV,.024),coverage(UV,-.024));
		c = mix(c*1.14,aura,edge*.69);
	}
	c *= .63 + .37 * heel;
	ALBEDO = courtyard ? c*.48 : vec3(0.);
	EMISSION = courtyard ? c*.68 + sky*.04 : c;
	ALPHA = paint.a;
}

// Sample the same directional shadow map as the stone, even for transparent poses.
void light() {
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(.64,.73,.84), vec3(1.08,1.035,.99),ATTENUATION);
}
