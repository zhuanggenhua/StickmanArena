shader_type spatial;
render_mode fog_disabled, cull_disabled, ambient_light_disabled, specular_disabled;
uniform float focus;
uniform vec3 sun_dir;
uniform bool aiming;
varying vec3 world_pos;
varying vec3 surface;

void vertex() {
	world_pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 p = world_pos;
	vec3 n = normalize(surface);
	float lane = p.x + .53*p.z - 1.2;
	float key = max(0.,dot(n,normalize(sun_dir)));

	float beam = exp(-.058*lane*lane);
	vec3 pigment = pow(max(COLOR.rgb, vec3(.001)),vec3(.43));
	vec3 ambient = vec3(.70,.77,.85);
	vec3 rim = vec3(.84,.75,.58);
	vec3 c = pigment * (ambient*(.81+.25*n.y) + key*rim*(.37+.34*beam));
	c += vec3(.21,.212,.21)*(.90+.22*n.y);
	float grain = fract(sin(dot(floor(p*106.),vec3(32.78,83.11,12.05)))*1478.);
	c *= (.968+.064*grain)*(.97+.03*cos(p.x*8.4+p.z*4.5));
	// Small votive lights flank the stairs. Pools on the masonry are in world space.
	float step_z = clamp(floor((-p.z-5.04)/2.125+.5),0.,4.);
	vec3 lamp = vec3(2.27,1.118+.59*step_z,5.04+step_z*2.125);
	float d = length(vec3(abs(p.x),p.y,-p.z)-lamp);
	c += vec3(1.,.49,.125)*.7*exp(-d*3.25);
	if (COLOR.r > .94 && COLOR.b < .12) c=vec3(1.54,.83,.29)*(.96+.08*sin(TIME*4.1+p.x*27.));
	float distance_fog = smoothstep(4.,22.,-p.z);
	float veil = smoothstep(.2,5.,-p.y)*smoothstep(4.,16.,-p.z);
	float haze = clamp(.29*smoothstep(4.,10.,-p.z)+.60*distance_fog+.35*veil,0.,.96);
	vec3 air = vec3(.81,.86,.93);
	air += (vec3(.13,.09,.04))*exp(-.011*p.x*p.x);
	c = mix(c,air,haze);
	float eclipse = length(p - vec3(0.,2.37,-9.46));
	if (COLOR.r < .005 && COLOR.b > .92) {
		float v = clamp(eclipse / 1.166,0.,1.);
		c = mix(vec3(.31,.38,.49),vec3(1.,.78,.51),pow(v,12.));
		vec2 delta = p.xy-vec2(0.,2.37);
		float angle = atan(delta.y,delta.x);
		float tick = smoothstep(.92,1.,cos(angle*48.+TIME*.32));
		float dial = exp(-130.*abs(v-.84)) + .36*exp(-160.*abs(v-.79)) + tick*step(.82,v)*step(v,.93);
		float iris = exp(-2.1*v);
		float glint = pow(max(cos(4.*angle),0.),22.)*pow(1.-v,6.);
		vec3 tint = vec3(1.,.86,.51);
		c += tint*(.27*dial+.18*iris+glint*.82+.13*smoothstep(.43,.97,v)*sin(angle*3.+v*17.+TIME*.6));
		c += tint*exp(-30.*v);
	}
	c += vec3(.76,.62,.34)*smoothstep(1.1,1.19,eclipse)*exp(-max(eclipse-1.2,0.)*1.9)*.63;
	c += vec3(.35,.36,.41) * smoothstep(1.2,3.,p.y)*smoothstep(4.,7.,-p.z)*.24;
	float distance_from_gate = length(vec2(p.x,p.z+9.21));
	float along_steps = (1.-smoothstep(2.05,2.23,abs(p.x)))*smoothstep(4.5,7.,-p.z);
	c += vec3(.31,.235,.16)*along_steps*exp(-.22*distance_from_gate);
	c *= 1.-.47*smoothstep(2.65,6.3,p.z);
	c *= 1.-.36*smoothstep(7.2,11.,abs(p.x))*smoothstep(-3.1,.8,p.z);
	ALBEDO = mix(c,min(c,vec3(1.))*.94,.84)*(1.-.55*focus);
	if (aiming) ALBEDO *= vec3(.59,.58,.58);
}

void light() {
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(.79,.84,.88),vec3(1.04,1.01,.97),ATTENUATION);
}
