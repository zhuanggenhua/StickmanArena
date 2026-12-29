shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float age;
uniform bool source;

void fragment(){
	vec2 p = (UV-.5)*2.;
	float t = clamp(age,0.,1.);
	if (source) {
		float r = length(p);
		float delta = abs(r-.07-.86*(2.-t)*t);
		float rim = 1.-smoothstep(.009,.026,delta);
		float glow = exp(-delta*12.);
		ALBEDO = mix(vec3(.99,.40,.06),vec3(1.,.92,.54),rim);
		ALPHA = max(rim,.67*glow)*(1.-smoothstep(.27,1.,t));
	} else {
		// Two fronts rising from the floor. The open centre leaves each
		// ally's face, costume and health readout clear.
		float x = abs(p.x);
		float y = 1.-UV.y;
		float top = .20+.80*(1.-pow(1.-t,4.));
		float h = top-y-.24*x;
		float edge = abs(x-(.78-.32*pow(abs(y-.41),2.)));
		float crest = max(1.-smoothstep(.006,.025,abs(h)),1.-smoothstep(.008,.04,edge));
		float face = smoothstep(-.02,.0,h)*(1.-smoothstep(.76,.81,x));
		float light = .3+.44*x+.17*cos(15.*y-12.*age);
		vec3 turquoise = mix(vec3(.025,.43,.56),vec3(.33,1.,.95),light);
		ALBEDO = mix(turquoise,vec3(1.,.99,.74),crest);
		ALPHA = max(.19*light+.35*pow(x,3.),crest)*face*smoothstep(.0,.11,y)
			* smoothstep(.0,.1,t)*(1.-smoothstep(.38,1.,t));
	}
}
