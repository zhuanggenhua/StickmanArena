shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float age = 0.;
void fragment(){
	vec2 p = vec2(UV.x*2.-1.,1.-UV.y);
	float t = 1.-pow(1.-age,3.);
	float opacity = 0.;
	for(int i=0;i<12;i++){
		float n = float(i);
		float side = mod(n,2.)*2.-1.;
		float a = fract(n*.618+.3);
		vec2 center = vec2(side*(.09+t*(.25+.48*a)),.18+age*(.18+.36*fract(n*.31)));
		vec2 d = (p-center)/vec2(.14+.16*a,.09+.16*fract(n*.29));
		opacity = max(opacity,1.-smoothstep(.5,1.,length(d)/(.32+.69*t)));
	}
	float grit = 1.-smoothstep(.005,.038,abs(p.y-.17));
	opacity = max(opacity,grit*(1.-smoothstep(.25,.91,abs(p.x))));
	ALBEDO = mix(vec3(.51,.42,.32),vec3(.94,.86,.70),smoothstep(.12,.58,p.y));
	ALPHA = opacity*.72*(1.-smoothstep(.16,1.,age));
}
