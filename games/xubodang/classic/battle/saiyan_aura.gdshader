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

// Offset from a moving tip in local body coordinates.
vec2 hook_uv(vec2 uv) {
	return uv*vec2(.42,.514)-vec2(.232,.346);
}

vec2 jet_tip(float age,float back,float seed) {
	float snap = smoothstep(.0,1.17,age);
	float reach = .063+.053*age+.041*snap-.0038*age*age;
	float lift = .185+.079*age-.003*age*age+.034*snap;
	reach += (.105-.075*back)*smoothstep(2.,4.35,age);
	return vec2(reach+.033*back*snap,lift+back*(.101-.013*age)+.02*(seed-.5));
}

void vertex() {
	float t = seconds-gain_time;
	fade = 1.;
	local = VERTEX;
	plume = vec4(0.);
	if (pass_id==4 && COLOR.b>.5) {
		float launch = UV2.x;
		float age = seconds*30.-launch;
		if (launch<emission_window.x || launch>emission_window.y || age<=0. || age>=10.6) {
			VERTEX = vec3(0.);
		} else {
			float side = sign(VERTEX.x);
			float seed = fract(.382*launch+.29*side);
			float lane = (VERTEX.z-.04)/.24;
			float bloom = smoothstep(1.75,4.85,age);
			float height = VERTEX.z+age*VERTEX.y*(.91+.16*seed)+.072*lane*(1.-smoothstep(2.,5.,age));
			float half_span = mix(.062,.187+.083*lane,bloom);
			float y = height+(2.*UV.y-1.)*half_span;
			float x = .62*UV.x;
			VERTEX = vec3(facing*side*x,y,-.075-.055*seed);
			local = VERTEX;
			plume = vec4(seed,age,lane,-5.);
			fade = smoothstep(.2,1.8,age)*(1.-smoothstep(6.15,10.6,age));
		}
	} else if (pass_id==4 && UV2.y<0.) {
		float launch = UV2.x;
		float age = seconds*30.-launch;
		float side = sign(VERTEX.x);
		float back = 1.-step(0.,side);
		float seed = fract(launch*.381966+.27*side);
		if (launch<emission_window.x || launch>emission_window.y || age<=0. || age>=5.6) {
			VERTEX = vec3(0.);
		} else {
			// A single local patch follows the leading tip. The trailing
			// branch is free to separate within it without stretching the tip.
			vec2 head = jet_tip(age,back,seed);
			vec2 scale = vec2(.76+.19*back,.944+.036*back)*(.82+.18*abs(UV2.y));
			vec2 p = head+hook_uv(UV)*scale;
			float low = (1.-back)*(1.-step(.35,VERTEX.z));
			p.y += VERTEX.z-.305-low*(.047-.021*smoothstep(1.,2.25,age));
			p.x += .018*back-.032*low*(1.-smoothstep(1.,2.,age));
			VERTEX = vec3(facing*side*p.x,p.y,-.048-.037*seed);
			local = VERTEX;
			plume = vec4(seed,age,back,-3.);
			fade = -UV2.y;
		}
	} else if (pass_id==4) {
		// Particle data: signed horizontal speed, lift, birth height.
		// Only a living particle has any area, including during seeks.
		float side = sign(VERTEX.x);
		float launch = UV2.x;
		float key = fract(.381966*launch+.218*side);
		float seed = fract(key*.61+VERTEX.z*17.31+VERTEX.y*22.65);
		float foot = 1.-smoothstep(.032,.125,VERTEX.z);
		float delay = .54*seed;
		float age = seconds*30.-launch-delay;
		// Send the fastest tongue through the preceding wake. A vertical
		// stack of tips must not reach its brightest point at the same radius.
		float soft = COLOR.r;
		float fold = COLOR.g;
		float life = 7.83+.98*soft+.47*fold+1.41*seed+2.38*smoothstep(.045,.068,VERTEX.y);
		if (launch<emission_window.x || launch>emission_window.y || age<=0. || age>=life) {
			VERTEX = vec3(0.);
		} else {
			float high = smoothstep(.03,.07,VERTEX.y);
			float spread = 1.-exp(-.38*age);
			// Integrate drag, then lift the crest and roll the fastest
			// tongues back. The leading edge keeps travelling as it erodes.
			float kick = smoothstep(.18,2.96,age);
			float drag = mix(.155,.133,foot);
			float drift = (1.-exp(-drag*age))/drag*mix(.65,1.,kick);
			float rear = 1.-step(0.,side);
			float speed = 1.22+.142*key+.082*(seed-.5)+.125*rear*(1.-foot);
			speed *= (.94+.16*(seed-.44))*(1.-.08*high);
			float x = .055+abs(VERTEX.x)*drift*speed-.00024*age*age*high;
			float y = VERTEX.z+VERTEX.y*age*(.912+.182*seed)-.00053*age*age*high+.00042*age*age;
			float z = -.126+(.031+.079*spread)*sin(31.1*key+VERTEX.z*9.35);
			vec2 size = vec2(.036+.064*spread,.069+.107*spread)*(.89+.21*seed);
			// Keep the faster rear spray broad while it passes the next wave.
			size *= 1.+.26*high+(.105+.18*rear)*soft;
			size *= 1.+.07*smoothstep(.55,.72,y);
			size.y *= 1.+.13*smoothstep(.56,.76,y);
			size.x *= mix(.67,1.046,smoothstep(1.6,5.3,age))*(1.+.105*high);
			size.x *= 1.+.12*smoothstep(.56,.72,y);
			size.y *= mix(.65,.875,smoothstep(1.,4.,age))*(1.+.19*high);
			size *= 1.+.38*(1.-smoothstep(.035,.079,VERTEX.z));
			// Spread from the hip only after the crest has passed the arm.
			float birth = fold*(1.-smoothstep(.85,1.4,age));
			float fan = fold*smoothstep(2.42,4.7,age);
			x += fold*(.053*pulse(age,1.26,2.94,5.52)-.017*(1.-smoothstep(.7,2.35,age)))+.013*birth;
			y += .013*birth;
			size *= vec2(1.-.35*fold+.29*fan+.59*birth,1.-.11*fold+.52*fan+.46*birth);
			vec2 p = particle_uv(UV);
			float roll = smoothstep(.56,.806,y);
			float angle = (.585-.47*high+.29*(key-.41))*spread-.81*roll-.43*fan;
			angle += fold*.43*pulse(age,0.,2.52,4.9);
			vec2 delta = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*(p*size);
			x += delta.x;
			y += delta.y;
			VERTEX = vec3(facing*side*x,y,z+.044*p.x*(key-.5));
			local = VERTEX;
			plume = vec4(seed,age,age/life,high);
			fade = UV2.y*(1.-.73*foot*(1.-smoothstep(1.2,3.6,age)));
			// Soft follow-through behind a fast accent. The upper plume
			// opens as it rises, leaving room for the short hand curl.
			float open = smoothstep(1.45,3.3,age);
			fade *= mix(1.,.35+.65*open,max(high,soft)*(1.-fold));
			fade *= smoothstep(0.,.65-.32*birth,age)*(1.-smoothstep(.535,.985-.10*fold,age/life));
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
vec4 flame(vec2 uv,vec4 jet,float fold) {
	vec2 p = particle_uv(uv);
	float seed = jet.x;
	float age = jet.y;
	float progress = jet.z;
	float high = jet.w;
	vec2 flow = vec2(p.x-(.86-.77*high)*p.y,p.y);
	float grain = texture(field,vec2(seed,.47*seed)+flow*vec2(.68,.55)-vec2(.04,.099)*age).r;
	float curl = texture(field,vec2(.17,seed)+p*vec2(.38,.36)-vec2(.038,.061)*age).r;
	float comb = texture(wisps,vec2(.52*flow.x+seed,.31*p.y-.113*age)).r;
	// Move the whole crest with the curl. Keep fine striations inside
	// the flow so they cannot pull its silhouette into long needles.
	float roll = .56*curl+.34*grain+.10*comb;
	float split = smoothstep(.445+.135*fold,.86+.08*fold,progress);
	float crest = smoothstep(.21,.79,roll)*smoothstep(.12,.55,progress);
	float rough = .33*(roll-.5);
	float u = p.x-(.234+.055*seed)*crest-.064*sin(5.33*p.y+5.*seed-.42*age)-rough;
	float v = p.y-.164*(grain-.5)-.063*(comb-.5)-.098*crest;
	// As the lip rises its base trails the leading tip. Cut a notch into
	// the upper half so the two streams peel away at different speeds.
	float opening = fold*smoothstep(.40,.74,progress);
	u += opening*(.48*v*v-.18*v);
	float tip = .48*max(0.,v)+.22*max(0.,-v);
	float head = 1.-length(vec2((u+.03)*mix(1.86,3.13,smoothstep(-.46,.31,u)),v*1.24));
	head -= tip+split*(.68-.72*grain+.55*max(-u,0.));
	// Roll the leading edge outward while the softer inner lip peels off.
	float spread = fold*smoothstep(.3,.58,progress);
	head += spread*(.084+.16*grain-.19*abs(v));
	float notch = 1.-smoothstep(.01,.19,abs(u+.14*v+.05*grain));
	head -= opening*notch*smoothstep(-.12,.38,v);
	// A widening fringe peels off the moving fold as it cools.
	float fringe = smoothstep(.13,.68,progress);
	float density = smoothstep(-.59-.19*fringe,.85+.13*fringe,head);
	float burn = smoothstep(.03+.14*fringe,.295+.08*fringe,head+.097*roll)*(.38+.62*smoothstep(1.12,4.65,age));
	float haze = max(0.,1.-length(vec2(p.x+.13,p.y)))*(.84+.24*grain);
	float bounds = 1.-smoothstep(.77,1.,max(abs(p.x),abs(p.y)));
	// A single rising crest, lit already on its outward flight. Do
	// not go dark in the middle and relight against the far side.
	float flare = .41+.567*smoothstep(1.57+.66*seed,3.94+.56*seed,age);
	flare = mix(flare,.982,fold);
	// Cool the broken tips before the denser body of the wave fades.
	float cooling = smoothstep(.345,.72,progress)*(1.-density*density);
	// A low tongue loses its thin edges first as it lifts away.
	flare *= 1.-.102*(1.-high)*fringe*(1.-density);
	float cover = (density*.738+.417*haze)*bounds*flare;
	// The soft wake is drawn behind this moving head and shares its
	// lifetime. It cannot stay behind when the particle breaks up.
	float trail = 1.-smoothstep(.0,1.,length(vec2((p.x+1.32)/2.32,p.y)));
	float warmth = (.258-.232*fold)*trail*(.78+.42*grain)*smoothstep(.95,3.32,age)*(1.-smoothstep(.53,.924,progress));
	// The broad outer lip cools to gold first, then breaks apart.
	float lip = smoothstep(.31,.46,progress)*(1.-smoothstep(.54,.68,progress));
	vec3 color = mix(vec3(1.27,.666,.116),vec3(1.167,1.035,.77),burn*(1.-.94*cooling));
	color = mix(color,vec3(1.265,.815,.092),fold*(1.-.82*lip));
	return vec4(color*cover+vec3(1.054,.471,.051)*warmth,cover*.953+warmth*.91);
}

// Variable-width strokes follow the two lips of the rolling flame.
// The outside lip peels off later than the filament towards the body.
float taper(vec2 p, vec2 a, vec2 b, float base, float tip) {
	vec2 axis = b-a;
	float u = clamp(dot(p-a,axis)/dot(axis,axis),0.,1.);
	return length(p-a-u*axis)-mix(base,tip,u);
}

vec2 hook(vec2 point,float age,float back,float seed,float bud) {
	if (age<=0. || age>=4.2) return vec2(0.);
	float open = smoothstep(.83,2.07,age);
	float burn = smoothstep(1.53,3.89,age);
	vec2 p = point/(.105-.012*bud);
	float line = texture(wisps,vec2(.33*p.x+seed,p.y*.18-.14*age)).r;
	float grain = texture(field,p*vec2(.53,.34)+vec2(seed,-age*.155)).r;
	float rip = .103*(line-.5)+.119*(grain-.5);
	p.x += .029*sin(4.6*p.y+3.4*seed+.68*age)+rip;
	p.y += .038*sin(5.1*p.x-seed-age)+.071*(grain-.5);
	float thickness = (.87-.583*open-.213*burn)*(1.-.14*bud);
	float fold = smoothstep(.74,2.14,age);
	vec2 root = vec2(-1.03+.05*back-.21*bud,-1.57+.19*back+.52*open-.22*bud);
	// The fist jet wraps behind the wrist. As it opens the inner
	// point lifts first, leaving a longer diagonal on the outer lip.
	float wrist = 1.-back;
	root += wrist*vec2(-.043*open,-.138+.792*open);
	root -= back*(1.-open)*vec2(.225,.151);
	vec2 spine = vec2(-.45-.24*fold,-.76+.28*open);
	vec2 bridge = vec2(-.255-.054*bud,-.32+.17*open);
	vec2 peak = vec2(.116-.23*fold,.155-.245*fold);
	vec2 bend = vec2(.022+.124*fold,-.482+.08*open);
	vec2 tail = vec2(-.29+.29*open,-1.17+.18*open)-wrist*open*vec2(.604,1.161);
	peak += vec2(.088,.213)*open*(wrist+.5*bud);
	vec2 stem = mix(root,spine,.54)+vec2(-.09+.174*back*(1.-open),-.05);
	float stem_width = .112*thickness+.021*(1.-back)*open;
	// Keep a wedge of hot gas at the turn after the stem has thinned.
	float lip = thickness+(.232+.188*bud+.108*wrist)*open*(1.-burn);
	float d = taper(p,root,stem,.004,stem_width);
	if (wrist>.5 && age<2.07) {
		vec2 heel = mix(root,stem,.435);
		d = min(d,taper(p,heel,root+vec2(-.31,.71),.177*thickness,.002)+.37*open);
	}
	d = min(d,taper(p,stem,spine,stem_width,.29*thickness));
	d = min(d,taper(p,spine,bridge,.29*thickness,.321*lip));
	d = min(d,taper(p,bridge,peak,.311*lip,.024*lip));
	d = min(d,taper(p,bridge,bend,.265*lip,.166*lip));
	d = min(d,taper(p,bend,tail,.166*lip,.004));
	// Unequal secondary points grow out of the hot core, then dissolve.
	vec2 chip = vec2(.183+.07*seed-.21*open,-.214-.56*open);
	d = min(d,taper(p,bend,chip,.149*lip,.0));
	d = min(d,taper(p,spine,vec2(-.76,-.51-.14*open),.224*thickness,.0));
	// Soften the turning lip without widening the receding wrist trail.
	float fringe = smoothstep(-1.12,-.35,p.y);
	float core = 1.-smoothstep(-.082-.022*fringe,.099+.064*fringe,d);
	float warm = 1.-smoothstep(-.073-.019*fringe,.226+.076*fringe,d);
	float life = smoothstep(.01,.69,age)*(1.-smoothstep(1.28,3.72,age));
	float torn = smoothstep(-.25,.18,grain+.32*line-burn*.93);
	return vec2(core,warm)*life*torn;
}

vec4 folded_jet(vec2 uv,vec4 jet) {
	float seed = jet.x;
	float age = jet.y;
	float back = jet.z;
	vec2 p = hook_uv(uv);
	vec2 hot = hook(p,age,back,seed,0.);
	float late = age-(1.05+.21*seed);
	vec2 split = jet_tip(age,back,seed)-jet_tip(max(0.,late),back,seed);
	split += vec2(.002,.052+.006*back);
	if (back > .5) hot = max(hot,hook(p+split,late,back,1.-seed,1.));
	// On leaving the hook the leading lip blows open, carrying the
	// same crest out into the larger rising wave. No world-space rim.
	if (age>2. && age<5.) {
		float spread = smoothstep(2.,4.42,age);
		vec2 q = p+vec2(.017,.018+.017*spread);
		q.x -= (.62-.15*back)*q.y;
		q /= mix(vec2(.026,.04),vec2(.087,.118),spread);
		float grain = texture(field,q*vec2(.45,.298)+vec2(seed,-.116*age)).r;
		float comb = texture(wisps,vec2(.29*q.x+seed,q.y*.356-.17*age)).r;
		float torn = .58*(grain-.5)+.48*(comb-.5);
		float gas = 1.-length(q*vec2(1.,.82))+torn-.21*abs(q.y);
		gas -= 1.02*smoothstep(3.18,5.,age)*(1.2-grain);
		vec2 veil = smoothstep(vec2(-.32,-.62),vec2(.58,.28),vec2(gas));
		hot = max(hot,veil*pulse(age,2.,3.28,5.)*.61);
	}
	float flare = max(pulse(age,0.,1.,3.28),.75*back*pulse(late,0.,1.,3.11));
	float air = .22*flare*exp(-31.*length(p+vec2(.022,.053)));
	vec3 gold = mix(vec3(1.23,.566,.045),vec3(1.32,1.059,.196),hot.x);
	float density = .66*hot.x+.337*hot.y+air;
	return vec4(gold*density,.91*density);
}

// Curved wave packets travel out of the body and shear upward.
// Coordinates below are in actor heights, not fixed screen pixels.
vec4 pressure_front(vec2 uv,vec4 jet) {
	float seed = jet.x;
	float age = jet.y;
	float upper = jet.z;
	float h = local.y/.555;
	float x = abs(local.x)/.565;
	float u = uv.y*2.-1.;
	float front = (1.-exp(-.46*age))*mix(.44,1.,smoothstep(.9,4.65,age));
	float turn = h-.665;
	float rear = 1.-step(0.,local.x*facing);
	float radius = .645+rear*(.12-.15*smoothstep(.68,1.17,h))-.555*turn*turn-.033*max(0.,h-1.08);
	float phase = age-.93*u;
	float advance = (.13+(radius-.13)*front)+.017*(age-5.3)+.16*(seed-.5);
	float off = x-advance;
	vec2 stream = vec2(off-.46*(h-.066*age),h-.055*age);
	float curl = texture(field,vec2(.83*seed,seed)+stream*vec2(.82,.63)).r;
	float wisp = texture(wisps,vec2(1.16*stream.x+seed,.46*stream.y-.062*age)).r;
	float ridge = smoothstep(.23,.78,.42*curl+.58*wisp);
	// The leading face sheds short outward fans. Advect their bases
	// with the moving front and sweep their tips up as it rolls over.
	float jacket = h-off*(.51+.54*upper+1.38*off)-.052*age+.066*(wisp-.5)+.069*(curl-.5);
	float torn = texture(field,vec2(.92*seed-.037*age+.98*off,3.39*jacket)).r;
	float tuft = smoothstep(.43,.89,.8*torn+.2*wisp);
	// Sweep a tapered tail back towards the launch point. The bend
	// unwinds as the small diagonal tongue opens into a broad front.
	float ribs = 1.-abs(upper*2.-1.);
	float bud = ribs*(1.-smoothstep(1.9,3.8,age));
	float delta = off+.021*u-.059*(curl-.46)-.033*(ridge-.52)*front;
	delta += bud*(.046*u*u-.092*u+.023*(wisp-.5));
	float width = mix(.029+.069*rear,.164-.081*rear,smoothstep(.90,1.26,h))*(.91+.18*seed);
	width = mix(.052,width,smoothstep(1.85,4.,age))*(1.-.76*bud*abs(u));
	float tip = tuft*smoothstep(3.2,6.7,age)*smoothstep(.19,.42,h);
	float d = delta/(width+.053*tip*smoothstep(-.014,.043,delta)*(1.-smoothstep(.10,.197,delta)));
	float fringe = 1.-smoothstep(.31+.17*rear,1.,abs(u)+.13*(curl-.5));
	float density = exp(-1.5*d*d);
	float core = smoothstep(.23,.97,density+.13*(curl-.5));
	float halo = exp(-.42*d*d);
	float heat = smoothstep(2.84,5.05,phase)*(1.-smoothstep(6.,8.75,phase));
	// A visible launch leads the expanding sheet. As it fans out,
	// its brighter leading edge takes over from the compact origin.
	float start = (.22+.62*ribs)*(1.-smoothstep(1.5,4.86,age));
	// The rear jet emerges from behind the elbow. Keep its base
	// translucent until it has cleared the trailing shoulder fold.
	start *= 1.-.57*rear*ribs*(1.-smoothstep(1.45,2.48,age));
	float power = (.07+.93*max(heat,start)+.19*ribs*pulse(age,2.3,3.72,4.9))*fringe*smoothstep(.058,.189,h);
	float cover = (.766*density+.19*halo)*power;
	vec3 color = mix(vec3(1.26,.59,.058),vec3(1.24,1.083,.608),core);
	float glow = .048*power*exp(-8.*abs(delta+.123));
	return vec4(color*cover+vec3(1.25,.56,.03)*glow,cover*.93+glow);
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
		vec4 gas;
		if (plume.w < -4.) gas = pressure_front(UV,plume);
		else if (plume.w < -2.5) gas = folded_jet(UV,plume);
		else {
			// Let the fast ankle spray clear the figure before it recedes.
			float disperse = smoothstep(.063,.206,local.y)*smoothstep(2.9,4.45,plume.y);
			gas = flame(UV,plume,COLOR.g)*(1.-.735*disperse*(1.-COLOR.g)*(1.-blast));
		}
		vec4 volume = gas*fade*(1.+.18*blast)*smoothstep(-.012,.063,t)*smoothstep(.0,.035,local.y);
		rgb = volume.rgb;
		// A passing spray carries gold without a second white crest.
		if (COLOR.r>.5) rgb *= vec3(.998,.735,.448);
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
