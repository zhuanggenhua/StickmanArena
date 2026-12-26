shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D actor_tex : source_color, filter_linear, repeat_disable;
uniform float phase;
uniform float brightness = 1.0;
uniform bool ki = false;
uniform bool chakra = false;
void fragment(){
	vec2 px = 1.0 / vec2(textureSize(actor_tex,0));
	float body = texture(actor_tex,UV).a;
	float outer = 0.0;
	float inner = 1.0;
	for(int i=0;i<8;i++){
		float a = float(i)*0.785398;
		float sample_a = texture(actor_tex,UV+vec2(cos(a),sin(a))*px*2.4).a;
		outer = max(outer,sample_a);
		inner = min(inner,sample_a);
	}
	float fall = 1.0-smoothstep(0.73,0.96,phase);
	float edge = smoothstep(0.07,0.28,phase)*(outer-inner);
	float flash = exp(-pow(abs(phase-0.49)*16.0,2.0));
	float sweep = exp(-abs(UV.y - (0.81-1.3*(phase-0.43)))*15.0);
	float power = smoothstep(0.36,0.5,phase);
	ALBEDO = vec3(1.0,0.66,0.14)+vec3(0.0,0.23,0.44)*edge;
	ALPHA = fall*clamp(edge*0.65+body*(flash*0.38+power*(0.14+0.4*sweep)),0.0,1.0);
	if (ki) {
		ALBEDO = vec3(0.72,1.0,1.0);
		ALPHA = smoothstep(0.19,0.28,phase)*fall*(0.94*(outer-body)+0.34*(body-inner));
	}
	if (chakra) {
		float seal = smoothstep(0.23,0.39,phase)*(1.0-smoothstep(0.79,0.92,phase));
		float ripple = sin(74.0*UV.y+34.0*phase+sin(38.0*UV.x));
		float focus = exp(-length((UV-vec2(0.5,0.54))*vec2(20.0,19.0)));
		ALBEDO = vec3(0.04,0.75,1.0);
		ALPHA = seal*(0.52*(outer-body)+0.24*(body-inner)+0.10*body+0.38*body*focus)*(0.87+0.13*ripple);
	}
	ALBEDO *= brightness;
}

