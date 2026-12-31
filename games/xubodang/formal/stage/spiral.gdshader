shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float winding;
uniform float elapsed;
uniform float burst = -1.;

// A plane centred in the 3D palm space. Retain its world scale as the
// camera pulls in. The ribbons have independent angular and radial motion.
void vertex() {
	vec4 center = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	POSITION = PROJECTION_MATRIX * (center + vec4(VERTEX.xy,0.,0.));
}

uniform float flight;

void fragment() {
	vec2 p = UV*2.-1.;
	float t = max(burst,0.);
	float contact = step(0.,burst);
	float shock = contact*(1.-smoothstep(.012,.078,t));
	float press = contact*smoothstep(0.,.13,t);
	float release = smoothstep(.218,.315,t);
	float radius = .176*mix(.17,1.,winding)*(1.+.15*press+.10*shock-.48*release);
	vec2 q = p/radius;
	q.x *= 1.+.31*press;
	float r = length(q);
	float a = atan(q.y,q.x+.00001);
	float depth = sqrt(max(0.,1.-r*r));
	vec3 ice = vec3(.32,.93,1.);
	vec3 white = vec3(.92,1.,1.);
	vec3 sea = vec3(.01,.25,.73);
	// Opposing arcs sweep at different depths across a shaded sphere.
	float whirl = a+elapsed*9.-depth*2.6;
	float wave = sin(5.*whirl+1.7*sin(3.*a+elapsed*8.)+.8*sin(9.*r-elapsed*12.));
	float fibre = pow(.5+.5*cos(16.*whirl+2.3*sin(a*7.-elapsed*18.)),5.);
	float rim = 1.-smoothstep(.02,.10,abs(r-.94));
	float core = 1.-smoothstep(.03,.74,r);
	float lace = smoothstep(.40,.95,wave);
	vec3 c = mix(sea,ice,.33*depth+.33*lace+.3*fibre);
	c = mix(c,white,clamp(core+.68*rim+.57*lace*depth+shock,0.,1.));
	float mask = 1.-smoothstep(.94,1.03,r);
	float glow = .54*exp(-1.95*max(0.,r-.86));
	float alpha = max(mask,glow);
	// Wind leaves the palm backwards, then wraps round the target under pressure.
	float orbit = a+elapsed*5.;
	float band = r-1.19-.19*sin(orbit*3.+elapsed*5.);
	float ribbon = (1.-smoothstep(.008,.066,abs(band)))*smoothstep(-.65,.57,sin(orbit*3.));
	float wake = 0.;
	for(int i=0;i<3;i++){
		float side = float(i)-1.;
		float dx = -p.x;
		float y = p.y + side*(.11+.08*dx) + (.025+.038*abs(dx))*sin(11.*dx+elapsed*25.+side*3.);
		float strip = 1.-smoothstep(.0,.024,abs(y));
		wake = max(wake,strip*smoothstep(.08,.24,dx)*(1.-smoothstep(.22,.86,dx)));
	}
	float light = max(ribbon,wake*flight*(1.-contact));
	c = mix(c,ice,light);
	alpha = max(alpha,light)*(1.-release);
	if (burst >= 0.) {
		// A short radial snap gives way to broken curls travelling past the victim.
		float k = smoothstep(.13,.47,t);
		vec2 v = vec2((p.x-.28*k)*.83,p.y);
		float front = length(v);
		float theta = atan(v.y,v.x+.00001);
		float swirl = 3.*theta-t*26.+front*8.;
		float d = front-.22-.32*k-.045*sin(swirl);
		float arc = (1.-smoothstep(.003,.033,abs(d)))*smoothstep(-.05,.7,sin(swirl+1.));
		float strand = (1.-smoothstep(0.,.015,abs(d-.06)))*smoothstep(.2,.9,cos(2.*swirl));
		float fan = (arc+.72*strand)*smoothstep(-.12,.11,p.x+.12*abs(p.y));
		float rays = pow(.5+.5*cos(13.*a+2.*sin(5.*a)+front*4.),14.);
		float spray = rays*smoothstep(.1,.22,front)*(1.-smoothstep(.32,.67,front));
		float flash = shock*(1.-smoothstep(.1,.48,front))*(.6+.4*cos(9.*a));
		float wind = max(flash+spray*(1.-smoothstep(.035,.14,t)),fan*(1.-smoothstep(.24,.47,t)));
		c = mix(c,mix(ice,white,.56+shock*.4),clamp(wind,0.,1.));
		alpha = max(alpha,wind);
	}
	ALBEDO = c;
	ALPHA = clamp(alpha,0.,1.)*smoothstep(0.,.18,winding)*(1.-smoothstep(.87,.99,length(p)));
}
