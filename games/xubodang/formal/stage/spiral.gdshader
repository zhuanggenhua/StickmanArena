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

void fragment() {
	vec2 p = (UV-.5)*2.;
	float t = max(burst,0.);
	float shock = 1.-smoothstep(.0,.135,t);
	float fire = step(0.,burst);
	float tail = 0.;
	if (burst >= 0.) {
		// Fist crosses the body in a held-cel cut. Carry the direction
		// through the contact, keeping the back half narrow at the wrist.
		float x = -p.x;
		float streak = abs(p.y+.032*x+.078*sin(9.*x+elapsed*12.)*x);
		tail = (1.-smoothstep(.0,.085,streak))*(1.-smoothstep(.04,.94,x))*step(0.,x)*shock;
		p.x *= 1.+.3*shock;
	}
	float size = mix(.035,.206,winding)+fire*.046*shock;
	float r = length(p)/size;
	float a = atan(p.y,p.x+.00001);
	float spin = elapsed*7.5 - r*1.70;
	float fold = .5+.5*sin(4.*(a+spin)+.76*sin(3.*a-6.*elapsed));
	float edge = r-.07*fold;
	float fade = 1.-smoothstep(.055,.24,t);
	float core = 1.-smoothstep(.28,.38,edge);
	float wave = .5+.5*cos(3.*(a+spin)-2.*r+.6*sin(5.*a+spin));
	float ink = smoothstep(.15,.18,wave);
	float paper = smoothstep(.82,.91,wave+.08*fold-.12*r);
	vec3 blue = vec3(.018,.28,.64);
	vec3 cyan = vec3(.075,.82,1.);
	vec3 cream = vec3(1.,.994,.87);
	vec3 c = mix(blue,cyan,ink*(1.-.48*r));
	c = mix(c,cream,max(core,paper));
	float face = 1.-smoothstep(.83,.87,edge);
	float outer = (1.-smoothstep(1.16,1.23,edge))*smoothstep(.87,.94,fold);
	float glint = 1.-smoothstep(.018,.054,abs(edge-.88));
	c = mix(c,cream,max(outer,glint));
	float alpha = max(face,max(outer,glint));
	float mist = .46*exp(-1.1*max(r-1.,0.)*max(r-1.,0.));
	c = mix(vec3(.025,.68,1.),c,alpha);
	alpha = max(alpha,mist)*fade;
	// The rim turns at a different speed from the core. The short broken
	// arcs open and collapse as the orb tightens before contact.
	float orbit = a+elapsed*4.9;
	float band = r-1.13-.14*sin(orbit*3.+elapsed*5.);
	float strand = (1.-smoothstep(.008,.058,abs(band))) * smoothstep(.0,.5,sin(orbit*3.));
	float hair = (1.-smoothstep(.009,.033,abs(band-.12)))*smoothstep(.4,.74,cos(orbit*3.));
	c = mix(c,vec3(.55,.97,1.),max(strand,hair));
	alpha = max(alpha,max(strand,hair)*fade);
	if (burst >= 0.) {
		// Twist the outer contour into broken crests, not a second orb.
		float k = clamp(t/.37,0.,1.);
		float radius = .23+.61*(1.-(1.-k)*(1.-k));
		float arc = .5+.5*sin(5.*a-14.*t+length(p)*8.);
		float d = abs(length(p)-radius+.103*arc);
		float crest = (1.-smoothstep(.008,.018+.075*(1.-k)*arc,d))*smoothstep(.21,.55,arc);
		float j = a*1.90986;
		float seed = fract(sin(floor(j)+.3)*564.75);
		float shard = 1.-smoothstep(.0,.135,abs(fract(j)-.47));
		shard *= smoothstep(.1,.36,length(p))*(1.-smoothstep(.0,.31,abs(length(p)-radius*seed-.18)));
		float spray = max(crest,shard)*(1.-smoothstep(.13,.36,t));
		spray *= smoothstep(-.52,-.17,p.y+.34*abs(p.x)) * (1.-smoothstep(.85,.99,r*size));
		c = mix(c,mix(cyan,cream,step(.76,arc)),max(spray,tail));
		alpha = max(alpha,max(spray,tail));
	}
	ALBEDO = c;
	ALPHA = alpha * smoothstep(0.,.15,winding);
}
