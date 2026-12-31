shader_type canvas_item;
render_mode unshaded;
uniform float focus;
uniform bool skylight;
uniform vec3 wind = vec3(0.);

void fragment() {
	vec3 c = texture(TEXTURE,UV).rgb;
	vec2 v = abs(UV-.5)*2.;
	float edge = smoothstep(.6,1.38,length(v));
	float shade = .21*edge + .20*smoothstep(.79,1.,v.x) + .17*smoothstep(.65,1.,v.y);
	if (skylight) {
		c *= 1.-edge*.02;
	} else {
		c *= 1.0 - min(.76,shade);
	}
	float corner = length((UV-vec2(.03,.03))*vec2(4.9,4.4));
	c = mix(c,vec3(.025,.075,.12),.79*(1.-smoothstep(.18,1.12,corner))*(1.-focus));
	// Streaks travel against the lunge. Leave a clear window for the hands.
	if(wind.y>0. || wind.z>0.){
		float rim = smoothstep(.33,1.08,length(v*vec2(1.,1.2)));
		float row = (UV.y-.47)*(1.+.34*UV.x)*119.;
		float seed = fract(sin(floor(row)*12.724)*4375.21);
		float x = fract(UV.x*.89+wind.x*(1.1+seed*2.)+seed*13.);
		float trace = smoothstep(.24,.88,x)*(1.-smoothstep(.88,1.,x));
		float hair = 1.-smoothstep(.01,.19,abs(fract(row)-.5));
		float speed = rim*wind.y*trace*(.16+.74*hair)*seed;
		// The moving environment trails only at the periphery of the shot.
		float clear = smoothstep(.10,.33,abs(UV.y-.42));
		vec2 flow = vec2(.028,(UV.y-.47)*-.010)*rim*wind.y*(.25+.75*clear);
		vec3 streak = vec3(0.);
		for(int i=1;i<=5;i++){
			streak += texture(TEXTURE,clamp(UV-flow*float(i)*.2,vec2(.0),vec2(1.))).rgb;
		}
		c = mix(c,streak*.2,clamp(.82*rim*wind.y,0.,.84));
		c = mix(c,vec3(.68,.92,1.),speed);
		c += vec3(.30,.67,.94)*wind.z*(.73-.48*rim);
	}
	COLOR = vec4(c,1.);
}
