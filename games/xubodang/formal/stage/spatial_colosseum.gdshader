shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform int layer;
uniform float focus;
uniform bool aiming;
varying vec3 face;
varying vec3 pos;

void vertex() {
	face = NORMAL;
	pos = VERTEX;
	if (layer == 2) {
		float tip = smoothstep(.0,.24,VERTEX.y-floor(VERTEX.y));
		VERTEX.x += .026*tip*sin(TIME*8. + VERTEX.x*11.);
		VERTEX.y += .053*tip*cos(TIME*9. + VERTEX.z*13.);
	}
}

void fragment() {
	// The mesh stores linear pigment and occlusion per corner.
	vec3 stone = pow(max(COLOR.rgb,vec3(.001)),vec3(.52));
	if (layer == 0) {
		float light = clamp(.22 + dot(normalize(face),normalize(vec3(.46,.82,-.35))),0.,1.);
		stone *= mix(vec3(.79,.62,.66),vec3(1.34,1.16,.93),light);
		float grain = fract(sin(dot(floor(pos*76.),vec3(1.39,25.5,21.34)))*4791.);
		stone *= .978+.045*grain;
		stone += vec3(.18,.08,.05)*smoothstep(0.,9.,pos.y)*smoothstep(4.,14.,-pos.z);
	} else if (layer == 2) {
		stone = vec3(1.,.72,.36) + vec3(.25,.18,.28)*(.85 + .13*sin(5.0*TIME+pos.x*15.));
	}
	ALBEDO = stone * (1.0-focus*.52);
	if (aiming) ALBEDO *= vec3(.35,.34,.38);
}
