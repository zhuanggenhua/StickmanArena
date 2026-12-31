shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 flow;
uniform float age;
void fragment(){
	float u = UV.x;
	float v = UV.y-.5;
	float phase = u*9.-flow.x*26.;
	float arc = sin(u*3.14159);
	float band = .06+.14*arc;
	float y = abs(v-band*sin(phase));
	float z = abs(v+band*sin(phase+.8));
	float white = 1.-smoothstep(.006,.043,min(y,z));
	float edge = exp(-16.*min(y,z));
	float head = 1.+age*.116;
	float active_wave = smoothstep(-10.,-7.,age)*(1.-smoothstep(0.,5.,age));
	float tail = smoothstep(-.71,.0,u-head)*(1.-smoothstep(.0,.16,u-head));
	float wave = active_wave*tail*(1.-smoothstep(.03,.34,abs(v)));
	float spark = active_wave*(1.-smoothstep(.03,.24,length(vec2(u-head,v))));
	ALBEDO = mix(vec3(.03,.73,1.),vec3(.95,1.,1.),clamp(white+.65*wave+spark,0.,1.));
	ALPHA = clamp(flow.y*arc*((.43+.26*flow.z)*white+.42*edge)+wave+spark,0.,1.);
}
