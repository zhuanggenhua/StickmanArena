shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float age = 0.0;
uniform bool metal = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = age;
	float r = length(p);
	float a = atan(p.y, p.x + .00001);
	float aa = max(.01, fwidth(r));
	if (metal) {
		// A small flash at the rim, followed by short, outward chips.
		float flight = 1.0 - pow(1.0 - clamp(t / .23, 0.0, 1.0), 2.0);
		float core = exp(-35.0*r*r) * (1.0-smoothstep(.02,.11,t));
		float chip = 0.0;
		for(int i=0; i<10; i++){
			float k = float(i);
			float theta = -2.2 + .48*k + .14*sin(k*5.2);
			vec2 dir = vec2(cos(theta),sin(theta));
			vec2 v = p - dir*(.08 + flight*(.56+.21*cos(k*3.8))) - vec2(0., .13*flight*flight);
			float shape = abs(dot(v,dir))*.21 + abs(dot(v,vec2(-dir.y,dir.x)));
			chip = max(chip,1.0-smoothstep(.009,.027+aa,shape));
		}
		chip *= 1.0-smoothstep(.07,.23,t);
		ALBEDO = mix(vec3(1.,.47,.09),vec3(1.,.98,.82),clamp(1.6*core+.36*chip,0.,1.));
		ALPHA = clamp(core*1.5+chip,0.,1.);
	} else {
		// One blue-white contact opens into a broken lip on the incoming side.
		float phase = smoothstep(.012,.236,t);
		float radius = .43 + .39 * phase;
		float outer = 1.0-smoothstep(radius-aa,radius+aa,r);
		float cut = length(p + vec2(.17+.13*phase,-.19*(1.-phase)));
		float inner = smoothstep(-.1,.18,cut-radius*phase*1.24);
		float crescent = outer * mix(1.0,inner,smoothstep(.025,.158,t));
		float lip = 1.0-smoothstep(.012,.039+aa,abs(r-radius));
		float arc = smoothstep(-.54,.25,cos(a)+.21*sin(6.*a));
		float fade = 1.0-smoothstep(.146,.295,t);
		ALBEDO = mix(vec3(.53,.62,1.),vec3(.89,1.,1.),smoothstep(.0,.031,t)*(1.-.58*lip));
		ALPHA = fade*clamp(.94*crescent + lip*arc + .16*arc*exp(-14.*abs(r-radius)),0.,1.);
	}
}
