shader_type spatial;
render_mode fog_disabled, cull_disabled, ambient_light_disabled, specular_disabled;
uniform float focus;
uniform vec3 sun_dir;
uniform bool aiming;
varying vec3 world_pos;
varying vec3 surface;
#include "moss.gdshaderinc"
#include "olive.gdshaderinc"

void vertex() {
	// The silk is part of the imported mesh. Its free end moves with the wind,
	// while the knot remains anchored at the sword hilt, including in shadow passes.
	if (COLOR.r > .25 && COLOR.g < .02 && COLOR.b < .025) {
		float loose = smoothstep(3.44,4.99,VERTEX.x);
		VERTEX.y += .083*loose*sin(3.6*VERTEX.x-TIME*2.2);
		VERTEX.z += .066*loose*sin(4.2*VERTEX.x-TIME*2.2);
	}
	world_pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment() {
	vec3 p = world_pos;
	if (COLOR.a>.375 && COLOR.a<.75 && olive_gap(p,COLOR.r)) discard;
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
	// Mineral streaks run through an entire carving, across costume seams.
	float strata = sin(13.*p.y + .63*p.x + .48*sin(3.1*p.x+1.7*p.z));
	float wash = .5+.5*sin(4.1*p.x+2.6*p.z+1.7*sin(p.y*.75));
	c *= 1.-smoothstep(9.,15.,-p.z)*(.05*wash+.07*smoothstep(.79,1.,strata));
	// Leaf and bark tags are independent of the ivy and scrub palette.
	if (COLOR.a < .75) {
		c = olive_color(p,COLOR.rgb,COLOR.a>.375,key);
	} else if (COLOR.g>COLOR.r*1.08 && COLOR.g>COLOR.b*1.26) {
		// Keep the canopy's broad value gradient on both sides of each leaf.
		vec2 foliage = p.xz + p.y*vec2(.89,1.14);
		float spray = .59*moss_noise(foliage*4.8)+.41*moss_noise(foliage*13.2);
		float tip = smoothstep(.084,.43,COLOR.g);
		tip += .37*(spray-.5)+.145*n.y+.095*smoothstep(2.,3.9,p.y);
		c = mix(vec3(.229,.34,.325),vec3(.573,.666,.451),clamp(tip,0.,1.));
		c += .048*key+.019*grain;
	} else if (abs(COLOR.r-COLOR.g)<.075 && abs(COLOR.b-COLOR.g)<.072) {
		// Upturned ledges, the foot of walls and the damp side of the ravine.
		float shoulder = max(n.y,0.);
		float foot = 1.-smoothstep(.12,.61,abs(p.y));
		float damp = .21+.402*shoulder+.185*foot+.145*(1.-key);
		// Worn stair treads and exposed masonry stay largely bare.
		float stair = (1.-smoothstep(1.,2.62,abs(p.x-6.4)))*(1.-smoothstep(.8,2.1,abs(p.z+5.9)));
		damp *= (1.-.62*stair)*(1.-.81*smoothstep(10.,23.,-p.z));
		c = weathered(c,p,damp);
	}
	// A bank of cold mist separates the garden from the distant monuments.
	float distance_fog = smoothstep(7.,33.,-p.z);
	float veil = smoothstep(3.,17.,-p.y)*smoothstep(5.,12.,-p.z);
	float haze = clamp(.24*smoothstep(7.,21.,-p.z)+.27*distance_fog+.17*veil,0.,.94);
	vec3 air = mix(vec3(.71,.82,.92),vec3(.94,.929,.89),smoothstep(-4.,15.,p.x));
	c = mix(c,air,haze);
	// The lower arcade and distant roofs dissolve into the same cloud bank.
	float mist = smoothstep(11.,30.,-p.y)*smoothstep(8.,20.,-p.z);
	mist = max(mist,.51*smoothstep(36.,48.,-p.z));
	c = mix(c,vec3(.94,.956,.97),mist*.83);
	c *= 1.-.33*smoothstep(3.8,7.1,p.z);
	if (!aiming) {
		c += vec3(.16,.17,.17) * (1.-focus) * (1.-smoothstep(.45,1.,c.g));
	}
	// Cinnabar and oxblood are the two silk materials in ForgottenLand.blend.
	if (COLOR.r > .25 && COLOR.g < .02 && COLOR.b < .025) {
		vec3 silk = mix(vec3(.58,.13,.115),vec3(.97,.26,.14),COLOR.r);
		c = silk * (.84+.22*abs(n.z)) + vec3(.11,.05,.03)*key;
	}
	ALBEDO = mix(c,min(c,vec3(1.))*.94,.84)*(1.-.55*focus);
	// On a low close-up the nearest monument can line up with the attacker's
	// head. Let the fog swallow the distant bridge as the camera moves in.
	float close_mist = smoothstep(.36,.94,focus)*smoothstep(9.,14.,-p.z);
	ALBEDO *= 1.-close_mist;
	EMISSION = vec3(.46,.48,.50)*close_mist;
	if (aiming) ALBEDO *= vec3(.59,.58,.58);
}

void light() {
	float fog = smoothstep(9.,26.,-world_pos.z);
	vec3 sunlight = mix(vec3(.68,.76,.82),vec3(1.04,1.01,.97),ATTENUATION);
	DIFFUSE_LIGHT += ALBEDO * mix(sunlight,vec3(1.),fog);
}
