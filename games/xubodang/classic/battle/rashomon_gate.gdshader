shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform vec3 edge_color : source_color;
uniform float floor_y;
varying float elevation;
void vertex(){
	elevation=(MODEL_MATRIX*vec4(VERTEX,1.)).y-floor_y;
}
void fragment(){
	if(elevation<0.) discard;
	if(COLOR.r>.99){
		vec4 pigment=texture(face,UV);
		if(pigment.a<.45) discard;
		ALBEDO=pigment.rgb;
	}else{
		ALBEDO=edge_color*COLOR.r*mix(.55,1.,UV.x);
	}
}
