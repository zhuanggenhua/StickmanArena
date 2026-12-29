shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform bool leaves;
#include "res://games/xubodang/formal/stage/moss.gdshaderinc"
#include "res://games/xubodang/formal/stage/olive.gdshaderinc"
varying vec3 surface;
varying vec3 point;
void vertex() {
	point = VERTEX;
	surface = MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	if (leaves && olive_gap(point,COLOR.r)) discard;
	float key = max(0.,dot(normalize(surface),vec3(.59,.68,-.43)));
	vec3 c = olive_color(point,COLOR.rgb,leaves,key);
	ALBEDO = .95*(c+vec3(.16,.17,.17)*(1.-smoothstep(.45,1.,c.g)));
}
void light() {
	float sun = max(0.,dot(normalize(surface),vec3(.59,.68,-.43)));
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(.86,.905,.965),vec3(1.02,1.,.96),ATTENUATION) * (leaves ? 1. : .94+.17*sun);
}
