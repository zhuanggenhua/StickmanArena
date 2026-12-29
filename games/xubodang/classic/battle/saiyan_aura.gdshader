// 141: the same golden updraft from ignition through full power.
// All phases run on the seekable round clock.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform int pass_id;
uniform float facing;
uniform vec2 flanks;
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

// Two open streams. The tall lobes drive out with the measured head-height
// motion, while shorter branches leave the stream across the lane.
vec4 mantle(vec3 p, float t, float lift) {
	float y = p.y;
	float side = step(0.,p.x*facing);
	float x = abs(p.x);
	float wind = texture(field,vec2(.37*side+.73*t,y*2.7-.34*t)).r-.5;
	float fuel = texture(wisps,vec2(p.x*2.75+p.z*.41+wind*.08,y*.74-.94*t)).r;
	float h = y-.026*wind-.024*fuel;
	float high = smoothstep(.245,.535,h);
	// Start close to the body. Let the hot mass, not just its outline,
	// travel from the hips to the outside in the first four display frames.
	float surge = smoothstep(-.008,.11,t-.073*y);
	float kick = pulse(t-.057*y,.034,.126,.262);
	float extent = mix(flanks.x-.027,flanks.y,side);
	float axis = mix(.211+.137*smoothstep(.012,.298,h),.573*extent,high);
	axis += .020*wind + .012*sin(25.*h-16.*t+3.7*side);
	axis *= mix(.39,1.,surge)+.107*kick;
	float dx = x-axis+.34*p.z*p.z;
	float along = y - dx*(.57+.18*high);
	// Stagger the wide, fast outward sprays. The trail stays hot near
	// the root for a moment as its tip moves diagonally out and cools.
	float cell = 8.35*along+.34*side+.097*wind;
	float row = floor(cell);
	float seed = fract(row*.61803+.31*side);
	float beat = (4.2+1.97*seed)*t+seed*7.57;
	float key = fract(floor(beat)*.754878+row*.38197+.45*side);
	float age = fract(beat);
	float front = smoothstep(.0,.69,age);
	float crest = .304+.27*key+.104*age;
	float ridge = 1.-smoothstep(0.,.22+.167*seed,abs(fract(cell)-crest));
	float life = pulse(age,0.,.42,1.);
	float stretch = (.041+.057*key)*front;
	float jet = life*ridge;
	vec2 uv = vec2(.19*side+.24*x+.31*p.z,along-.153*t);
	float flame = texture(field,uv*vec2(1.67,4.1)+wind*.074).r;
	float shred = texture(wisps,uv*vec2(3.4,7.3)+vec2(.11*wind,.117*t)).r;
	float churn = smoothstep(.27,.92,.78*flame+.43*shred);
	float d = dx-.017*(churn-.43)-.029*jet;
	float edge = stretch*ridge+.026*churn+.014*wind+.019*(shred-.5);
	float spray = smoothstep(-.071,-.01,dx)*(1.-smoothstep(.0,.023,dx-edge));
	float width = (.032+.017*churn+.012*life+.006*kick)*mix(.5,1.,smoothstep(.025,.167,y));
	float core = 1.-smoothstep(.008,width,abs(d));
	float tip = 1.-smoothstep(.81,.97,h-.028*churn);
	float depth = 1.-smoothstep(.038,.131,abs(p.z));
	float start = mix(.01,.005+.025*(1.-fuel),surge);
	float root = smoothstep(start,start+.087,y+.024*wind);
	float heat = max(core,spray*(.12+.72*life))*depth*tip*root;
	float burn = max(core*core,.49*spray*life)*smoothstep(.048,.177,y);
	// Only a warm, transparent air column behind the actor. No radial
	// shell or continuous bed of fire linking the two feet.
	float back = 1.-smoothstep(-.119,-.01,p.z);
	float mist = back*(1.-smoothstep(-.107,.012,dx))*tip;
	mist *= (.136+.064*fuel+.04*wind)*smoothstep(.021,.286,y);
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
