shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float floor_y;
uniform float strike;
varying float elevation;
void vertex(){
	elevation=(MODEL_MATRIX*vec4(VERTEX,1.)).y-floor_y;
}
void fragment(){
	if(elevation<0.) discard;
	ALBEDO=COLOR.rgb+vec3(1.,.51,.14)*strike*(.18+.68*exp(-abs(elevation-1.)*2.));
}
