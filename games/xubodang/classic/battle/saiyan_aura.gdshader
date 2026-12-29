// 141: the same golden updraft from ignition through full power.
// All phases run on the seekable round clock.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform int pass_id;
uniform float facing;
uniform vec2 flanks;
uniform vec2 waves;
uniform vec2 release_age;
uniform vec2 previous_age;
uniform float shoulder_release;
uniform float seconds;
uniform float gain_time;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D wisps : filter_linear,repeat_enable;
uniform sampler2D spark : filter_linear,repeat_disable;
uniform sampler2D pose : filter_linear,repeat_disable;
varying vec3 local;
varying float fade;

float pulse(float t,float start,float peak,float end) {
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t));
}

void vertex() {
	float t = seconds-gain_time;
	fade = 1.;
	local = VERTEX;
	if (pass_id==3) {
		float u = fract(VERTEX.y+seconds*(.74+UV2.x*.83));
		float radius = .55+.46*u;
		vec3 p = vec3(VERTEX.x*radius,.74*u+.065*u*u,VERTEX.z*radius);
		float angle = VERTEX.x*1.29+UV2.y*.29-.14;
		float mantle_age = smoothstep(.0,.128,t);
		// Carry the front sparks out to the flanks as the shoulders open.
		float near_air = smoothstep(-.04,.07,p.z);
		p.x += sign(p.x)*(.018+.089*near_air)*mantle_age;
		vec2 size = vec2(.014+.003*mantle_age,(.031+.042*UV2.x)*(1.-.05*mantle_age))*(.55+UV2.y);
		vec2 card = (UV-.5)*size;
		p.xy += mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*card;
		VERTEX = p;
		fade = smoothstep(0.,.12,u)*(1.-smoothstep(.65,1.,u));
	}
}

// Track the same pocket of hot gas from the body to the expanding front.
// The bottom outruns the crown, leaving an upward curl above the elbow.
// Distances are object-space, age is measured in 30 Hz display frames.
vec2 ejection(float age, float x, float y, float radius, float z, float side) {
	if (age < 0. || age >= 5.7 || y > .69 || z > .024 || z < -.20) return vec2(0.);
	float u = clamp(age/4.65,0.,1.);
	float roll = .153+.169*u;
	float level = y-roll;
	float span = mix(.115,.171,u);
	float lift = level/span;
	float outward = smoothstep(-.76,5.30,age-.52*lift+.34*(1.-side));
	float center = mix(.058,radius+.018,outward);
	float dx = x-center;
	vec2 advected = vec2(3.86*dx+.61*side+.81*z, 2.88*level-.076*age);
	float n = texture(field,advected).r;
	float fold = texture(wisps,vec2(4.24*dx+.07*lift+.054*age+.64*side,level*1.24-.18*age)).r;
	float curl = .042*sin(4.4*lift+1.7*side+1.06*age)+.041*(n-.5);
	float thickness = (.026+.029*sin(3.14*u))*(.68+.72*n);
	float sheet = abs(dx-.6*curl)/thickness;
	float breakup = .32*n+.66*fold;
	float cloud = 1.-smoothstep(.33,1.65,.77*sheet+.68*abs(lift)-breakup);
	float tongue = 1.-smoothstep(.06,.93,sheet+.85*abs(lift)-breakup);
	float life = smoothstep(.05,1.45,age)*(1.-smoothstep(2.22,5.68,age));
	float deep = 1.-smoothstep(.024,.108,abs(z+.073));
	float heat = life*deep*(.074*cloud+.48*tongue)*smoothstep(.02,.104,y)*mix(1.04,.89,side);
	// A crest rolls up off the arm. The part nearest the wrist peels
	// away first while the upper curl catches light behind the shoulder.
	float seed = fract(floor(seconds*30.-age+.501)*.381966+.438*side);
	float sweep = smoothstep(.05,4.6,age);
	float cap = .359+.086*seed+.058*sweep;
	float v = (y-.194)/(cap-.194);
	float arc = .076+.148*sweep + .023*sin(6.*v+age+3.2*seed)
		- .044*smoothstep(.74,1.14,v) + .032*(n-.5);
	float ribbon = abs(x-arc) / (.017+.029*fold+.012*seed);
	float crest = (1.-smoothstep(.13,1.35,ribbon))*pulse(v,-.06,.64,1.18);
	float peel = smoothstep(.12,1.,age)*(1.-smoothstep(1.55+v,3.1+1.55*v,age));
	float flare = crest*peel*deep*(.71+.45*seed);
	return vec2(max(heat,flare),max(1.18*tongue*life*deep,1.21*flare));
}

// The arriving pulse fans out and cools while the next one is forming.
vec2 front_heat(float age, float distance, float ridge, float intensity,
		float churn, float depth, float breadth, float travel) {
	float live = smoothstep(0.,.307,age)*(1.-smoothstep(.865,1.437,age));
	float fly = smoothstep(.12,1.12,age);
	float spread = mix(-.049,.051,fly)*travel;
	float width = (.026+.027*live+.013*churn)*breadth;
	float dx = distance-spread;
	float bias = .009*ridge + .021*(churn-.48);
	float edge = dx-bias;
	// The inner face rolls away first. Narrow forks break off in front.
	float core = 1.-smoothstep(.002,width,abs(edge)*mix(.83,1.14,fly));
	// A graded falloff over the entire plume replaces the pointed
	// cutout at its end. Rays cool as they extend away from the core.
	float length_out = (.023+.057*intensity)*ridge*smoothstep(.06,.72,age);
	float spray = smoothstep(-.064,.008,edge)*(1.-smoothstep(-.01,.048+length_out,edge));
	// Diffuse gold is transported with the outflow, reaching past its
	// bright core by several more pixels without sharpening the tip.
	float haze = smoothstep(-.025,.03,edge)*(1.-smoothstep(.016,.106+.57*length_out,edge));
	float heat = live*depth*(max(core,spray*(.31+.49*intensity))+.105*haze);
	return vec2(heat,live*max(core*core,.51*spray)*depth);
}

vec4 mantle(vec3 p, float t, float lift) {
	float y = p.y;
	float side = step(0.,p.x*facing);
	float x = abs(p.x);
	float wind = texture(field,vec2(.37*side+.73*t,y*2.7-.34*t)).r-.5;
	float fuel = texture(wisps,vec2(p.x*2.75+p.z*.41+wind*.08,y*.74-.94*t)).r;
	float h = y-.026*wind-.024*fuel;
	float high = smoothstep(.30,.51,h);
	float surge = smoothstep(-.008,.11,t-.073*y);
	float kick = pulse(t-.057*y,.034,.126,.262);
	float extent = mix(flanks.x-.022,flanks.y,side);
	float radius = mix(.205+.113*smoothstep(.012,.286,h),.573*extent,high);
	radius += .015*wind - .108*smoothstep(.492,.827,h);
	// The near pillar cuts across the left fighter's rear shoulder.
	// Keep the base of that front inside the clear part of the lane.
	radius -= (1.-side)*.031*smoothstep(.047,.22,h)*(1.-smoothstep(.372,.56,h));
	radius *= mix(.39,1.,surge)+.097*kick;
	// The rear shoulder opens up before the next, lower front overtakes it.
	float hollow = (1.-side)*shoulder_release*pulse(y,.26,.4,.556);
	radius -= .034*hollow;
	float newest = mix(release_age.x,release_age.y,side);
	float older = mix(previous_age.x,previous_age.y,side);
	// Impact travels up the side from the hand. Where a tongue hits,
	// the outside bows away and its inner edge lets go of the body.
	float delay = 3.3 + 1.85*smoothstep(.16,.41,y);
	float contact = max(pulse(newest,delay-1.72,delay,delay+1.64),
		pulse(older,delay-1.72,delay,delay+1.64));
	float push = (.039*contact-.009)*pulse(y,.072,.363,.51);
	float dx = x-radius-push+.34*p.z*p.z;

	// Shoulder timing is independent on each side. A pulse travels from
	// low to high, rolling through the limb instead of scaling an outline.
	float beat = mix(waves.x,waves.y,side);
	float phase = beat + .13 - .83*(y-.39) + .106*wind + .08*high*side
		+ .082*sin(12.*y-4.8*t+2.7*side) + .043*sin(29.*y-12.*t);
	float age = fract(phase);
	// Fan out from the body. Keep the ray origins independent of the
	// moving fronts so that tips fly outwards instead of scrolling up.
	float along = y - (x-.30)*(.1+.62*smoothstep(.081,.544,y));
	// Advect a turbulent fan instead of repeating triangular spikes.
	vec2 drift = vec2(2.83*along+.37*side+.188*p.z,1.78*x-1.23*t);
	float billow = texture(field,drift+vec2(.054*wind,.64*p.z)).r;
	float strands = texture(wisps,vec2(4.45*along+.16*side+.065*billow+.29*p.z,1.96*x-1.75*t)).r;
	float ridge = smoothstep(.14,1.,.73*billow+.53*strands);
	float intensity = smoothstep(.12,1.,.43*strands+.81*billow);
	vec2 uv = vec2(.19*side+.46*x+.31*p.z-.57*t,along-.137*t);
	float flame = texture(field,uv*vec2(1.67,4.1)+wind*.074).r;
	float shred = texture(wisps,uv*vec2(3.4,7.3)+vec2(.11*wind,.117*t)).r;
	float churn = smoothstep(.27,.92,.78*flame+.43*shred);
	float tip = 1.-smoothstep(.81,.97,h-.028*churn);
	float depth = 1.-smoothstep(.038,.131,abs(p.z));
	float root = smoothstep(.003,.108,y+.036*wind);
	float width = mix(.51,1.,smoothstep(.021,.167,y)) * mix(1.081,.898,side);
	width *= 1.-.315*hollow;
	// At the crown the measured shift of the whole front already
	// accounts for most of the lateral motion.
	float crown = smoothstep(.383,.495,y);
	float excursion = mix(.55,.906,side) * (.67+.33*smoothstep(.069,.235,y));
	float travel = (.24+.76*surge)*mix(excursion,.193,crown);
	// Allow a front to die behind the pillar while the next rolls in.
	age += (1.-side)*.082*sin(age*6.2831853);
	vec2 pulse_heat = front_heat(age,dx,ridge,intensity,churn,depth,width,travel)
		+ front_heat(age+1.,dx,ridge,intensity,churn,depth,width,travel);
	// Keep some of the dying front's light on the advancing tips when
	// the two cross in depth. Let the air behind them clear completely.
	float crossover = (1.-side)*pulse(age,.07,.23,.47);
	vec2 rising = ejection(newest,x,y,radius,p.z,side)
		+ ejection(older,x,y,radius,p.z,side);
	float arrival = max(pulse(newest,1.9,4.,6.),pulse(older,1.9,4.,6.));
	float swell = mix(.885,1.12,arrival);
	float heat = pulse_heat.x*root*tip*(1.-.24*hollow)*(1.+.15*crossover)*swell;
	float burn = min(1.,pulse_heat.y*mix(1.36+.38*crossover,1.05,side)*(1.-.66*hollow))*smoothstep(.041,.141,y);
	heat = max(heat,rising.x);
	burn = max(burn,clamp(rising.y,0.,1.));
	// Air behind the actor stays transparent when the front has gone.
	float back = 1.-smoothstep(-.119,-.01,p.z);
	float mist = back*(1.-smoothstep(-.123,.027,dx))*tip;
	mist *= (.094+.065*fuel+.04*wind)*smoothstep(.021,.286,y);
	float alpha = .49*heat + mist;
	vec3 rgb = mix(vec3(1.21,.68,.12),vec3(1.16,1.038,.623),burn)*.511*heat;
	rgb += vec3(1.044,.523,.068)*mist;
	float reveal = 1.-smoothstep(.0,.176,y-lift*.91-.086*fuel);
	return vec4(rgb,alpha)*reveal;
}

void fragment() {
	float t = seconds-gain_time;
	// One continuous field. Gather low, compress, then open from the
	// ground past the shoulders within four frames of the form change.
	float drive = smoothstep(-.62,-.42,t)*(1.-.72*smoothstep(-.30,-.024,t));
	float blast = pulse(t,0.,.113,.263);
	float lift = smoothstep(-.016,.119,t);
	float power = max(.56*drive,lift);
	float height = mix(.442*drive,1.,lift);
	vec3 gold = vec3(1.,.573,.027);
	vec3 hot = vec3(1.29,.97,.29);
	vec3 rgb = vec3(0.);
	float alpha = 0.;
	if(pass_id==1) {
		vec2 q = UV-.5;
		float noise = texture(field,q*2.9-t*.19).r;
		float depth = 1.-smoothstep(.035,.41,length(q)+.07*(noise-.5));
		vec2 contact = vec2((abs(q.x)-.213)*9.,q.y*9.);
		float pool = depth*depth*(.12+.22*noise)*(.32*power+.48*blast);
		pool += (1.-smoothstep(.06,1.,length(contact)))*(.064+.135*noise)*lift;
		rgb = gold*pool + vec3(.039,.025,.002)*depth*lift*noise;
		alpha = pool*.21;
	} else if(pass_id==2) {
		vec2 texel = 2.1/vec2(textureSize(pose,0));
		float body = texture(pose,UV).a;
		float outer = max(max(texture(pose,UV+vec2(texel.x,0.)).a,texture(pose,UV-vec2(texel.x,0.)).a),
			max(texture(pose,UV+vec2(0.,texel.y)).a,texture(pose,UV-vec2(0.,texel.y)).a));
		float edge = max(0.,outer-body)*power;
		rgb = hot*edge*(1.02+.065*blast);
		alpha = edge*.82;
	} else if(pass_id==4) {
		vec4 volume = mantle(local,t,height)*power;
		rgb = volume.rgb;
		alpha = volume.a;
	} else {
		float ember = texture(spark,vec2(.565+.432*UV.y,.194+.102*UV.x)).r;
		float live = max(.42*drive,.93*lift);
		alpha = ember*fade*live;
		// A near-white heart with a golden edge, kept legible in the haze.
		vec3 cinder = mix(hot,vec3(1.48,1.32,.75),smoothstep(.20,.68,ember));
		rgb = cinder*(.84+.19*blast+.113*lift)*alpha;
	}
	// Let the high flame die first. The residual light at the boots and
	// the rim on the live actor linger through the recovery.
	float high_fall = pass_id==4 ? smoothstep(.18,.8,local.y) : 0.;
	float decay = 1.-smoothstep(2.461-.061*high_fall,2.64-.06*high_fall,t);
	alpha *= decay;
	ALBEDO = transported(rgb*decay);
	ALPHA = clamp(alpha,0.,1.);
}
