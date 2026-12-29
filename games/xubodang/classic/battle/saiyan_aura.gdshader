// 141: the same golden updraft from ignition through full power.
// All phases run on the seekable round clock.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform int pass_id;
uniform float facing;
uniform vec2 flanks;
uniform vec2 waves;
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

// A front is born on the inside, expands, then burns out on the outside.
// The previous and next fronts can both be present, with clear air between.
vec2 front_heat(float age, float distance, float ridge, float intensity,
		float churn, float depth, float breadth, float travel) {
	float live = smoothstep(0.,.328,age)*(1.-smoothstep(.844,1.415,age));
	float fly = smoothstep(.12,1.12,age);
	float spread = mix(-.049,.051,fly)*travel;
	float width = (.026+.027*live+.013*churn)*breadth;
	float dx = distance-spread;
	float bias = .009*ridge + .021*(churn-.48);
	float edge = dx-bias;
	// The inner face rolls away first. Narrow forks break off in front.
	float core = 1.-smoothstep(.002,width,abs(edge)*mix(.83,1.14,fly));
	float fang = (.021+.057*intensity)*ridge*smoothstep(.11,.74,age);
	float spray = smoothstep(-.052,.005,edge)*(1.-smoothstep(.0,.027,edge-fang));
	float heat = live*max(core,spray*(.29+.61*intensity))*depth;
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
	float radius = mix(.22+.096*smoothstep(.012,.29,h),.573*extent,high);
	radius += .015*wind - .037*smoothstep(.485,.79,h);
	// The near pillar cuts across the left fighter's rear shoulder.
	// Keep the base of that front inside the clear part of the lane.
	radius -= (1.-side)*.037*smoothstep(.047,.22,h)*(1.-smoothstep(.456,.64,h));
	radius *= mix(.39,1.,surge)+.097*kick;
	// The rear shoulder opens up before the next, lower front overtakes it.
	float hollow = (1.-side)*shoulder_release*pulse(y,.26,.4,.556);
	radius -= .034*hollow;
	float dx = x-radius+.34*p.z*p.z;

	// Shoulder timing is independent on each side. A pulse travels from
	// low to high, rolling through the limb instead of scaling an outline.
	float beat = mix(waves.x,waves.y,side);
	float phase = beat - 1.03*(y-.39) + .121*wind + .127*high*side
		+ .082*sin(12.*y-4.8*t+2.7*side) + .043*sin(29.*y-12.*t);
	float age = fract(phase);
	// Fan out from the body. Keep the ray origins independent of the
	// moving fronts so that tips fly outwards instead of scrolling up.
	float along = y - (x-.30)*(.1+.62*smoothstep(.081,.544,y));
	float cell = 12.4*along+.42*side+.147*wind;
	float row = floor(cell);
	float seed = fract(row*.61803+.31*side);
	float scatter = fract((3.84+2.57*seed)*t+seed*6.72);
	float crest = .38+.24*seed+.11*wind;
	float ridge = 1.-smoothstep(0.,.24+.15*seed,abs(fract(cell)-crest));
	// Split each broad spray into fast thin strands as it loses heat.
	float strands = texture(wisps,vec2(16.6*along+.2*side-.083*t,1.94*x-1.84*t)).r;
	ridge = clamp(ridge*(.54+.64*strands)+.38*strands,0.,1.4);
	float intensity = .16+.84*pulse(scatter,0.,.46,1.);
	vec2 uv = vec2(.19*side+.46*x+.31*p.z-.57*t,along-.137*t);
	float flame = texture(field,uv*vec2(1.67,4.1)+wind*.074).r;
	float shred = texture(wisps,uv*vec2(3.4,7.3)+vec2(.11*wind,.117*t)).r;
	float churn = smoothstep(.27,.92,.78*flame+.43*shred);
	float tip = 1.-smoothstep(.81,.97,h-.028*churn);
	float depth = 1.-smoothstep(.038,.131,abs(p.z));
	float root = smoothstep(.004,.089,y+.024*wind);
	float width = mix(.76,1.,smoothstep(.033,.182,y)) * mix(1.065,.942,side);
	width *= 1.-.315*hollow;
	// At the crown the measured shift of the whole front already
	// accounts for most of the lateral motion.
	float crown = smoothstep(.383,.495,y);
	float excursion = mix(.58,.854,side) * (.68+.32*smoothstep(.069,.235,y));
	float travel = (.24+.76*surge)*mix(excursion,.193,crown);
	// Allow a front to die behind the pillar while the next rolls in.
	age += (1.-side)*.076*sin(age*6.2831853);
	vec2 pulse_heat = front_heat(age,dx,ridge,intensity,churn,depth,width,travel)
		+ front_heat(age+1.,dx,ridge,intensity,churn,depth,width,travel);
	// Keep some of the dying front's light on the advancing tips when
	// the two cross in depth. Let the air behind them clear completely.
	float crossover = (1.-side)*pulse(age,.07,.23,.47);
	float heat = pulse_heat.x*root*tip*(1.-.24*hollow)*(1.+.15*crossover);
	float burn = min(1.,pulse_heat.y*mix(1.33+.37*crossover,1.05,side)*(1.-.66*hollow))*smoothstep(.041,.141,y);
	// Air behind the actor stays transparent when the front has gone.
	float back = 1.-smoothstep(-.119,-.01,p.z);
	float mist = back*(1.-smoothstep(-.123,.027,dx))*tip;
	mist *= (.115+.067*fuel+.04*wind)*smoothstep(.021,.286,y);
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
