shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_disable;
uniform bool duel;
uniform float focus;
uniform bool aiming;
uniform int act;
uniform vec2 parallax;

void vertex() {
	POSITION = vec4(VERTEX.xy, -0.9999, 1.0);
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pan = (uv - 0.5) / (1.0 + focus * 0.28) + parallax;
	if (duel) {
		vec3 c = mix(vec3(.75,.30,.18),vec3(1.,.84,.55),smoothstep(.0,.25,uv.y));
		c += vec3(.57,.6,.48)*exp(-length((uv-vec2(.52,.19))*vec2(1.77,1.))*7.);
		ALBEDO = c * (1.0 - focus * 0.38);
	} else if (act == 1 || act == 2 || act == 5) {
		vec2 origin = vec2(0.5,act == 1 ? 0.588 : 0.5);
		vec2 view = pan + origin;
		if (act == 2) view.y += 0.052;
		vec3 c = textureLod(landscape, view,focus*3.5).rgb;
		vec3 air = act == 1 ? vec3(0.86,0.65,0.45) : vec3(0.55,0.73,0.82);
		c = mix(c,air,0.07+0.29*smoothstep(0.13,0.38,uv.y));
		ALBEDO = c * (1.0-0.5*focus);
	} else {
		// Only sky beyond the imported city, arches, statues and staircase.
		vec2 ray = pan+vec2(.5);
		float glow = exp(-4.7*length((ray-vec2(.73,.08))*vec2(1.1,.62)));
		vec3 sky = mix(vec3(.56,.71,.83),vec3(.94,.95,.97),smoothstep(-.08,.25,ray.y));
		ALBEDO = (sky + glow*vec3(.28,.16,.05))*(1.-focus*.49);
		ALBEDO = mix(ALBEDO,vec3(.46,.48,.50),smoothstep(.36,.94,focus));
	}
	if (aiming) ALBEDO *= vec3(.57,.59,.61);
}
