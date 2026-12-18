shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D albedo : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform int layer = -1;
varying vec3 world;
varying vec3 facing;
varying vec3 pigment;
varying float distance_to_camera;

void vertex() {
	if (layer == 4) {
		float hem = clamp((6.1-VERTEX.y)*.21,0.,1.);
		VERTEX.z += hem*.18*sin(TIME*2.4+VERTEX.x*1.9+VERTEX.y*1.5);
		VERTEX.x += hem*.083*sin(TIME*1.9+VERTEX.y*2.);
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	distance_to_camera = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz);
}

float hash(float n) {
	return fract(sin(mod(n, 731.) * 41.51) * 2536.48);
}

// The old straw triangles are narrower than one pixel. Paint broad locks over
// the curved mesh, with a filtered fringe along each roof's actual eave.
vec3 straw(vec3 p) {
	vec2 span = vec2(2.93, 2.53);
	if (p.y > 7.55) span = vec2(7.72,.91);
	else if (abs(p.x) > 13.84) span = vec2(1.76,1.47);
	else if (p.z > -12.02 || (abs(p.x)<2.27 && p.y<4.46 && p.z>-12.75))
		span = vec2(3.25,1.19);
	float v = clamp((p.y-span.x)/span.y,0.,1.);
	float u = (p.x + .046*sin(3.0*v+p.x*.7) + .08*v*p.x)*12.;
	float seed = mix(hash(floor(u)),.5,smoothstep(.51,1.4,fwidth(u)));
	float fiber = smoothstep(.0,.14,fract(u))*(1.-smoothstep(.76,1.,fract(u)));
	float rag = v+.07*(seed-.5)+.025*fiber;
	vec3 c = mix(vec3(.38,.14,.15),vec3(.91,.48,.115), smoothstep(-.03,.19,rag));
	c = mix(c,vec3(1.,.72,.19),smoothstep(.13,.53,rag));
	c = mix(c,vec3(1.,.83,.32),smoothstep(.60,.95,rag));
	c *= .96+.085*seed + .046*fiber;
	c -= vec3(.15,.12,.04)*(1.-smoothstep(.1,.25,fract(u)))*(1.-smoothstep(.0,seed*.8+.09,v));
	return c;
}

void fragment() {
	vec3 c = texture(albedo,UV).rgb * COLOR.rgb;
	if (layer == 4) {
		c *= .93+.15*sin(world.x*5.+world.y*1.9+world.z*2.);
	} else if (layer == 2 && world.y>1.69 && world.z < -10.45 && (abs(world.x)>10.2 || abs(world.x)<5. || world.z < -11.98)) {
		c = straw(world);
	} else if (layer == 3) {
		float shade = dot(normalize(facing),vec3(-.6,.24,.55));
		c = mix(vec3(.26,.31,.61),vec3(.82,.58,.59),smoothstep(-.8,.85,shade));
		c = mix(vec3(.25,.52,.6),c,smoothstep(3.,10.,world.y));
	} else if (layer == 5) {
		float value = dot(c, vec3(.28,.56,.16));
		c = vec3(.78,.84,1.02)*value;
		c *= mix(.82,1.04,smoothstep(-9.5,-1.,world.z));
	} else if (layer == 6 && world.z < -11.4 && world.y<1.24 && c.r>c.g*1.6) {
		c = mix(c, vec3(.82,.275,.225),.44);
	}
	pigment = c;
	ALBEDO = vec3(1.);
}

void light() {
	float incidence = dot(normalize(facing),vec3(-.35,.755,.56));
	float sunny = smoothstep(.08,.23,incidence);
	if (layer == 2 || layer == 3) sunny = 1.;
	if (layer == 4) sunny = max(sunny,.65);
	vec3 lit = pigment * mix(vec3(.69,.66,.90),vec3(1.04,1.,.97),sunny);
	vec3 cool = pigment * vec3(.48,.45,.68)+vec3(.045,.038,.10);
	float visibility = smoothstep(.19,.82,ATTENUATION);
	if (layer == 2) visibility = max(.84,visibility);
	if (layer == 4) visibility = max(.86,visibility);
	lit = mix(cool,lit,visibility);
	float haze = smoothstep(20.,70.,distance_to_camera);
	vec3 rgb = mix(lit,vec3(.58,.73,1.),haze*.65);
	DIFFUSE_LIGHT += pow(max(rgb,vec3(.0)),vec3(1.96));
}
