// 141: the same golden updraft from ignition through full power.
// All phases run on the seekable round clock.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform int pass_id;
uniform float facing;
// Inclusive launch times on the 30 Hz round clock. Restricting this
// window stops new emission without killing particles already in flight.
uniform vec2 emission_window = vec2(0.,120.);
varying vec4 plume;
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

// Reserve extra width on the trailing side for the moving warm wake.
vec2 particle_uv(vec2 uv) {
	return vec2(4.9*uv.x-3.9,2.*uv.y-1.);
}

void vertex() {
	float t = seconds-gain_time;
	fade = 1.;
	local = VERTEX;
	plume = vec4(0.);
	if (pass_id==4) {
		// Particle data: signed horizontal speed, lift, birth height.
		// Only a living particle has any area, including during seeks.
		float side = sign(VERTEX.x);
		float launch = UV2.x;
		float key = fract(.381966*launch+.218*side);
		float seed = fract(key*.61+VERTEX.z*17.31+VERTEX.y*22.65);
		float foot = 1.-smoothstep(.032,.125,VERTEX.z);
		float lift = smoothstep(.093,.196,VERTEX.z);
		float shoulder = 1.-step(0.,UV2.y);
		float delay = .33*seed+(.39+.51*key)*lift*(1.-shoulder);
		float age = seconds*30.-launch-delay;
		float life = 8.72+1.54*seed;
		if (launch<emission_window.x || launch>emission_window.y || age<=0. || age>=life) {
			VERTEX = vec3(0.);
		} else {
			float high = smoothstep(.03,.07,VERTEX.y);
			float spread = 1.-exp(-.38*age);
			// Integrate drag, then lift the crest and roll the fastest
			// tongues back. The leading edge keeps travelling as it erodes.
			float kick = smoothstep(.18,2.96,age);
			float drift = (1.-exp(-.186*age))/.186*mix(.66,1.,max(.64*shoulder,kick));
			float speed = mix(1.163+.219*key+.113*(seed-.5),1.42,shoulder);
			// The near hand leads. On the far side the jet has to clear
			// the wider silhouette of the hair before it turns upward.
			float back_side = 1.-step(0.,side);
			float rear = shoulder*back_side;
			float push = .069*rear*smoothstep(0.,1.08,age)*smoothstep(.179,.258,VERTEX.z)*(1.-smoothstep(1.,4.,age));
			speed += back_side*(.27*shoulder+.264*lift*(1.-shoulder)*smoothstep(1.,4.,age));
			float x = .055+.011*shoulder+push+abs(VERTEX.x)*drift*speed-.00064*age*age*high;
			float y = VERTEX.z+.024*rear+VERTEX.y*age*(.933+.162*seed)-.00056*age*age*high+.00044*age*age;
			float z = -.126+(.031+.079*spread)*sin(31.1*key+VERTEX.z*9.35);
			vec2 size = vec2(.036+.064*spread,.069+.107*spread)*(.89+.21*seed);
			size *= 1.+.26*high;
			size *= 1.+.16*smoothstep(.55,.72,y);
			size.y *= 1.+.27*smoothstep(.56,.76,y);
			size.x *= 1.-.18*shoulder;
			size *= 1.+.38*(1.-smoothstep(.035,.079,VERTEX.z));
			vec2 p = particle_uv(UV);
			float roll = smoothstep(.54,.79,y);
			float angle = (.31-.51*high)*spread-1.07*roll;
			vec2 delta = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*(p*size);
			x += delta.x;
			y += delta.y;
			VERTEX = vec3(facing*side*x,y,z+.044*p.x*(key-.5));
			local = VERTEX;
			plume = vec4(seed,age,age/life,high-2.*shoulder);

			fade = abs(UV2.y)*(1.-.73*foot*(1.-smoothstep(1.2,3.6,age)));
			fade *= smoothstep(.0,mix(.65,.56,shoulder),age)*(1.-smoothstep(.59,1.,age/life));
		}
	} else if (pass_id==3) {
		float u = fract(VERTEX.y+seconds*(1.37+UV2.x*1.55));
		float radius = .55+.46*u;
		vec3 p = vec3(VERTEX.x*radius,.74*u+.065*u*u,VERTEX.z*radius);
		float angle = VERTEX.x*.62+UV2.y*.86-.43;
		float rise = smoothstep(.0,.128,t);
		// Carry the front sparks out to the flanks as the shoulders open.
		float near_air = smoothstep(-.04,.07,p.z);
		p.x += sign(p.x)*(.018+.089*near_air)*rise;
		vec2 size = vec2(.013+.003*rise,(.036+.045*UV2.x)*(1.-.05*rise))*(.55+UV2.y);
		vec2 card = (UV-.5)*size;
		p.xy += mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*card;
		VERTEX = p;
		fade = smoothstep(0.,.12,u)*(1.-smoothstep(.65,1.,u));
	}
}

// Work in the moving particle's frame. A broad translucent trailing
// fold feeds a yellow-white head. Break up the tail first as it flies.
vec4 flame(vec2 uv,vec4 jet) {
	vec2 p = particle_uv(uv);
	float seed = jet.x;
	float age = jet.y;
	float progress = jet.z;
	float shoulder = 1.-step(0.,jet.w);
	float high = jet.w+2.*shoulder;
	vec2 flow = vec2(p.x-(.86-.77*high)*p.y,p.y);
	float grain = texture(field,vec2(seed,.47*seed)+flow*vec2(.68,.55)-vec2(.04,.099)*age).r;
	float curl = texture(field,vec2(.17,seed)+p*vec2(.38,.36)-vec2(.038,.061)*age).r;
	float comb = texture(wisps,vec2(.52*flow.x+seed,.31*p.y-.113*age)).r;
	float rough = .23*(curl-.5)+.16*(grain-.5)+.093*(comb-.5);
	float split = smoothstep(.49,.97,progress);
	// Unequal forks on the leading side, swept along the moving front.
	float spike = pow(smoothstep(.29,.84,comb),2.)*smoothstep(.12,.55,progress);
	float u = p.x-.32*spike-.064*sin(5.33*p.y+5.*seed-.42*age)-rough;
	float v = p.y-.16*(grain-.5)-.28*(comb-.5)-.12*spike;
	float tip = .48*max(0.,v)+.22*max(0.,-v);
	float head = 1.-length(vec2((u+.03)*mix(1.86,3.13,smoothstep(-.46,.31,u)),v*1.24));
	head -= tip+split*(.68-.72*grain+.55*max(-u,0.));
	float density = smoothstep(-.36,.72,head);
	float burn = smoothstep(.014,.57,head+.11*comb)*(.38+.62*smoothstep(1.12,4.65,age));
	float haze = max(0.,1.-length(vec2(p.x+.13,p.y)))*(.84+.24*grain);
	float bounds = 1.-smoothstep(.77,1.,max(abs(p.x),abs(p.y)));
	float flare = .169+.85*smoothstep(2.18,5.41,age);
	flare += mix(.59,1.,shoulder)*(1.-smoothstep(1.16,3.27,age));
	float cover = (density*.811+.31*haze)*bounds*flare;
	// The soft wake is drawn behind this moving head and shares its
	// lifetime. It cannot stay behind when the particle breaks up.
	float trail = 1.-smoothstep(.0,1.,length(vec2((p.x+1.55)/2.35,p.y)));
	float warmth = .177*trail*(.78+.42*grain)*smoothstep(1.,3.68,age)*(1.-smoothstep(.41,.68,progress));
	vec3 color = mix(vec3(1.29,.658,.076),vec3(1.172,1.037,.579),burn);
	return vec4(color*cover+vec3(1.07,.57,.14)*warmth,cover*.953+warmth*.91);
}

void fragment() {
	float t = seconds-gain_time;
	float drive = smoothstep(-.62,-.42,t)*(1.-.72*smoothstep(-.30,-.024,t));
	float blast = pulse(t,0.,.113,.263);
	float lift = smoothstep(-.016,.119,t);
	float power = max(.56*drive,lift);
	vec3 hot = vec3(1.29,.97,.29);
	vec3 rgb = vec3(0.);
	float alpha = 0.;
	if(pass_id==1) {
		vec2 q = UV-.5;
		float noise = texture(field,q*2.9-t*.19).r;
		float pool = 1.-smoothstep(.033,.45,length(q*vec2(1.14,1.))+ .043*(noise-.5));
		float contact = 1.-smoothstep(.02,.167,length(vec2(abs(q.x)-.138,q.y)));
		float bounce = pool*(.74+.26*noise)*(.384*power+.14*blast)+.245*contact*lift;
		rgb = vec3(1.034,.771,.087)*bounce;
		alpha = bounce*.71;
	} else if(pass_id==2) {
		vec2 texel = 1.62/vec2(textureSize(pose,0));
		float body = texture(pose,UV).a;
		float outer = max(max(texture(pose,UV+vec2(texel.x,0.)).a,texture(pose,UV-vec2(texel.x,0.)).a),
			max(texture(pose,UV+vec2(0.,texel.y)).a,texture(pose,UV-vec2(0.,texel.y)).a));
		float edge = max(0.,outer-body)*power;
		rgb = hot*edge*(.96+.065*blast);
		alpha = edge*.82;
	} else if(pass_id==4) {
		vec4 volume = flame(UV,plume)*fade*smoothstep(-.012,.063,t)*smoothstep(.0,.035,local.y);
		rgb = volume.rgb;
		alpha = volume.a;
	} else {
		float ember = texture(spark,vec2(.565+.432*UV.y,.194+.102*UV.x)).r;
		ember = smoothstep(.016,.69,ember);
		float live = max(.42*drive,.93*lift);
		alpha = ember*fade*live;
		// A near-white heart with a golden edge, kept legible in the haze.
		vec3 cinder = mix(hot,vec3(1.39,1.209,.64),smoothstep(.20,.68,ember));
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
