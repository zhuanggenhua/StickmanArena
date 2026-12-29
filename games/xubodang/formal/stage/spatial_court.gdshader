shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
uniform sampler2D tiles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float focus;
uniform bool aiming;
uniform int act;
uniform vec2 contacts[4];
uniform int contact_count;
uniform vec3 flash_color : source_color;
uniform float flash;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(22.56,10.2);
	vec3 c = texture(tiles,(UV - 0.5)*vec2(0.940,0.858)+0.5).rgb;
	float sunpath = exp(-pow(abs(p.x + p.y * .53 - 1.20) * 0.37,2.0));
	float shade = smoothstep(0.4,1.0,length(p * vec2(0.12,0.28)));
	vec3 base = mix(vec3(0.57,0.74,0.90),vec3(1.02,0.92,0.71),0.78*sunpath);
	base *= mix(1.0,0.61,shade);
	if (act == 1) base *= vec3(1.13,0.82,0.63);
	if (act == 2) base = mix(base,vec3(1.04,0.94,0.82),0.62);
	if (act == 5) base *= vec3(0.74,0.9,0.93);
	if (act == 4) base *= vec3(.63,.82,1.03);
	float d = length(p);
	float a = atan(p.y, p.x);
	// Deliberately worn inlaid sun compass under the two formations.
	float ray = abs(fract(a*1.27324+0.5)-0.5);
	float star = 1.0-smoothstep(0.003,0.062,abs(d+ray*2.42-1.64));
	float ring = min(abs(d-1.84),abs(d-1.95));
	float marks = step(0.9,cos(a*64.0))*step(abs(d-1.894),0.052);
	float gild = max(max(1.0-smoothstep(0.009,0.03,ring),marks),star);
	// A cool penumbra and short backlight under the outer course of stones.
	float edge = abs(p.y);
	float spill = exp(-abs(p.y+4.34)*2.8);
	float dust = (.78+.22*cos(p.x*4.6))*(.75+.25*sin(p.x*2.3));
	float beam = exp(-pow((abs(p.x+.53*p.y-1.20)*.25),2.0));
	base *= 1.0-.58*smoothstep(3.58,5.,edge);
	vec3 stone = c * base;
	stone += c * vec3(.49,.39,.28)*spill*dust;
	stone += vec3(.42,.35,.30)*c*beam*(1.-smoothstep(-3.,3.,p.y));
	float shafts = .5+.5*cos(1.68*p.x+.92*p.y);
	stone *= .88+.12*shafts*shafts;
	stone += vec3(1.,.89,.70)*c*beam*shafts*.18;
	float trim = min(abs(edge-3.98),abs(edge-4.08));
	stone = mix(stone,vec3(.86,.65,.40),.4*(1.-smoothstep(.01,.04,trim)));
	if (act == 2) {
		stone = mix(stone,vec3(0.78,0.72,0.63),0.23);
		stone = mix(stone,vec3(0.64,0.16,0.09),gild*0.79);
		gild = 0.0;
	}
	stone = mix(stone,vec3(1.0,0.82,0.52),gild*c.r*0.76);
	if (act==0 || act==4) {
		// The curving stair descends onto this surface. Echo its joints and shadows.
		float radius = length((p+vec2(0.,-.19)) / vec2(9.45,5.23));
		float walls = smoothstep(.82,1.08,radius);
		stone *= 1.-.32*walls;
		stone += vec3(.59,.42,.19)*.42*exp(-abs(radius-.891)*210.);
		stone += vec3(.59,.42,.19)*.25*exp(-abs(radius-.861)*285.);
		float field = smoothstep(.28,.79,radius)*(1.-walls);
		stone *= 1.-.16*field*smoothstep(.6,.87,sin(2.4*(p.x+.53*p.y)));
		float reflected = exp(-abs(p.x+.53*p.y-1.2)*.57)*smoothstep(-2.,4.,-p.y);
		stone += reflected*vec3(.15,.128,.086);
		vec3 limestone = pow(max(c,vec3(.02)),vec3(.7)) * vec3(1.23,1.2,1.18);
		stone = mix(stone,limestone,.79) * mix(vec3(.88,.93,1.),vec3(1.03,1.,.96),beam);
		stone *= 1.-.22*walls;
		stone += .05*vec3(1.,.85,.58)*gild;
		// Diffuse daylight reaches both formations, outside the direct sun shaft.
		if (!aiming) {
			vec3 daylight = limestone * vec3(1.,1.04,1.06) * (1.-.13*walls);
			// The centre already receives direct and reflected sunlight.
			daylight *= mix(vec3(1.),vec3(.94,.96,.98),beam);
			stone = mix(stone,daylight,.64*(1.-focus));
			stone += vec3(.036,.023,.009)*gild*(1.-focus);
		}
	}
	if (flash > 0.) {
		float glow = 0.;
		for (int i=0; i<contact_count; i++) {
			glow = max(glow,exp(-length(p-contacts[i])*1.5));
		}
		stone += flash_color * flash * .34 * glow;
	}
	if (act!=0 && act!=4) {
		EMISSION = stone * (1.-focus*.43)*(aiming ? .36 : 1.);
		stone = vec3(0.);
	}
	ALBEDO = stone * (1.0-focus*0.43);
	if (aiming) ALBEDO *= vec3(.54,.54,.58);
}

void light() {
	vec3 fill = vec3(.59,.68,.8);
	if (!aiming) fill = mix(fill,vec3(.83,.89,.95),1.-focus);
	DIFFUSE_LIGHT += ALBEDO * mix(fill,vec3(1.09,1.05,1.),ATTENUATION);
}
