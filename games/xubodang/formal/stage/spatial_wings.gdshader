shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 pigment : source_color;
uniform float focus;
uniform bool aiming;
uniform int act;
varying vec3 face;
varying vec3 where;

void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	face = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec3 n = normalize(face);
	float sun = clamp(.1+dot(n, normalize(vec3(.63,.56,-.31))),.0,1.);
	vec3 cold = vec3(.26,.39,.62);
	vec3 warm = vec3(1.72,1.35,.80);
	if (act == 1) cold = vec3(.55,.37,.29);
	if (act == 2) cold = vec3(.68,.57,.45);
	vec3 c = pigment * mix(cold,warm,sun);
	float rim = 1.0-smoothstep(-4.9,-3.5,where.z);
	c = mix(c,vec3(.84,.71,.49),rim*.09);
	c *= (.35+.65*smoothstep(-.5,.02,where.y)) * (1.-.55*smoothstep(4.45,7.,where.z));
	c *= 1.-.30*smoothstep(4.3,4.95,abs(where.z));
	ALBEDO = c * (1.-focus*.57);
	if (aiming) ALBEDO *= vec3(.35,.34,.38);
}
