shader_type spatial;
render_mode ambient_light_disabled, specular_disabled;
uniform sampler2D tiles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int act;
uniform vec2 contacts[12];
uniform int contact_count;
uniform int vacancy_count;
uniform int summon_count;
uniform vec2 vacancies[12];
varying vec2 court_xz;

void vertex() {
	court_xz = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}
uniform vec3 flash_color : source_color;
uniform float flash;
#include "moss.gdshaderinc"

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
	if (act!=0 && act!=4) stone = mix(stone,vec3(.86,.65,.40),.4*(1.-smoothstep(.01,.04,trim)));
	if (act == 2) {
		stone = mix(stone,vec3(0.78,0.72,0.63),0.23);
		stone = mix(stone,vec3(0.64,0.16,0.09),gild*0.79);
		gild = 0.0;
	}
	if (act!=0 && act!=4) stone = mix(stone,vec3(1.0,0.82,0.52),gild*c.r*0.76);
	if (act==0 || act==4) {
		// The old paving fades into dry grass at the broken walls.
		vec3 limestone = pow(max(c,vec3(.02)),vec3(.7))*vec3(1.19,1.17,1.14);
		float fleck = sin(2.2*p.x+sin(4.2*p.y))+cos(3.1*p.y+.7*p.x)+sin(23.*p.x+19.*p.y)*.19;
		float bank = max(abs(p.x)-8.8,abs(p.y)-4.8);
		float patch = sin(.96*p.x+.55*p.y)+cos(1.49*p.y-.56*p.x);
		float grass = smoothstep(-.33,.46,bank+.18*fleck+.44*patch+(c.g-.49)*.48);
		stone = mix(limestone,vec3(.83,.80,.72),.19);
		stone *= mix(vec3(.88,.94,1.),vec3(1.06,1.02,.95),beam);
		stone = mix(stone,vec3(.82,.775,.52)*(.84+.21*c.g+.04*fleck),grass*.71);
		// Keep the court clear. Thin colonies track cracks in the outer stones.
		float edge_wet = smoothstep(-1.87,.04,bank+.16*fleck);
		if (edge_wet>0.) {
			float joint = 1.-smoothstep(.19,.47,c.g);
			float damp = edge_wet*(.62+.52*joint+.087*patch);
			stone = mix(stone,weathered(stone,vec3(p.x,0.,p.y),damp),edge_wet);
		}
		stone *= 1.-.20*smoothstep(2.8,5.1,p.y);
	}
	// Preview only free seats. Paired brackets mark the actual destinations.
	for (int i=0; i<vacancy_count; i++) {
		vec2 delta = abs(court_xz-vacancies[i]);
		vec2 edge = delta-vec2(.81,1.02);
		float border = max(edge.x,edge.y);
		float corner = smoothstep(-.38,-.33,min(edge.x,edge.y));
		float trace = corner*(1.-smoothstep(.012,.029,abs(border)));
		if (i<summon_count) {
			float plate = 1.-smoothstep(-.6,.02,border);
			stone = mix(stone,stone*vec3(.34,1.1,1.25)+vec3(.02,.16,.22),.58*plate);
			stone = mix(stone,vec3(.025,.23,.28),corner*(1.-smoothstep(.036,.062,abs(border))));
			stone = mix(stone,vec3(.54,1.,.98),trace);
		} else {
			stone = mix(stone,vec3(.18,.26,.27),.42*trace);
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
		EMISSION = stone;
		stone = vec3(0.);
	}
	ALBEDO = stone;
}

void light() {
	vec3 fill = vec3(.83,.89,.95);
	DIFFUSE_LIGHT += ALBEDO * mix(fill,vec3(1.09,1.05,1.),ATTENUATION);
}
