// 141: the same golden updraft from ignition through full power.
// All phases run on the seekable round clock.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform int pass_id;
uniform float facing;
uniform vec2 flanks;
uniform vec2 waist;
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
		float u = fract(VERTEX.y+seconds*(1.37+UV2.x*1.55));
		float radius = .55+.46*u;
		vec3 p = vec3(VERTEX.x*radius,.74*u+.065*u*u,VERTEX.z*radius);
		float angle = VERTEX.x*.62+UV2.y*.86-.43;
		float mantle_age = smoothstep(.0,.128,t);
		// Carry the front sparks out to the flanks as the shoulders open.
		float near_air = smoothstep(-.04,.07,p.z);
		p.x += sign(p.x)*(.018+.089*near_air)*mantle_age;
		vec2 size = vec2(.013+.003*mantle_age,(.036+.045*UV2.x)*(1.-.05*mantle_age))*(.55+UV2.y);
		vec2 card = (UV-.5)*size;
		p.xy += mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*card;
		VERTEX = p;
		fade = smoothstep(0.,.12,u)*(1.-smoothstep(.65,1.,u));
	}
}

// The inside lip of the flame does not travel with the spray. Slow pressure
// changes bend the column, while short jets punch through and disintegrate.
float travelling_fold(float dx, float age) {
	float trail = smoothstep(-2.84,-1.51,age)*(1.-smoothstep(-.86,.16,age));
	float d = dx-mix(-.142,.012,smoothstep(-2.9,.21,age));
	return trail*(1.-smoothstep(.006,.063,abs(d)));
}

vec4 mantle(vec3 p, float t, float lift) {
	float y = p.y;
	float side = step(0.,p.x*facing);
	float x = abs(p.x);
	float depth = 1.-smoothstep(.038,.129,abs(p.z));
	float wind = texture(field,vec2(.37*side+.49*t,y*2.7-.34*t)).r-.5;
	float fuel = texture(wisps,vec2(p.x*2.75+p.z*.41+wind*.08,y*.74-.94*t)).r;
	float h = y-.013*wind-.012*fuel;
	float surge = smoothstep(-.008,.11,t-.073*y);
	float kick = pulse(t-.057*y,.034,.126,.262);
	float high = smoothstep(.358,.492,h);
	float middle = mix(waist.x-.057,waist.y,side);
	float extent = mix(flanks.x-.033,flanks.y,side);
	float radius = mix(.204,.579*middle,smoothstep(-.064,.291,h));
	radius = mix(radius,.577*extent+.012*side*pulse(h,.365,.45,.55),high);
	// Above the hair, turn the flow inwards and broaden its broken crown.
	float turn = smoothstep(.535,.863,h+.044*wind);
	float crown = smoothstep(.60,.79,h);
	radius -= .152*turn+.058*crown;
	radius += .033*wind*turn+.044*turn*(fuel-.4);
	radius *= mix(.39,1.,surge)+.092*kick;
	float hollow = (1.-side)*shoulder_release*pulse(y,.308,.391,.508);
	float newest = mix(release_age.x,release_age.y,side);
	float older = mix(previous_age.x,previous_age.y,side);
	float delay = 3.35+1.81*smoothstep(.16,.41,y);
	float arrival = max(pulse(newest,delay-1.49,delay,delay+1.62),
		pulse(older,delay-1.49,delay,delay+1.62));
	float contact = arrival*pulse(y,.058,.249,.55);
	float dx = x-radius+.39*p.z*p.z+.061*hollow;
	// A sheared coordinate follows the direction of travel. Coarse
	// packets split into smaller, faster filaments at their leading edge.
	float beat = mix(waves.x,waves.y,side);
	float tilt = .29+.21*smoothstep(.03,.302,y)+.49*smoothstep(.43,.62,y);
	float along = y-(x-.31)*tilt;
	float flow = along+.021*wind-.025*beat+.032*side+.052*p.z;
	float billow = texture(field,vec2(flow*2.5,1.26*x-1.28*t+.26*p.z)).r;
	float grain = texture(wisps,vec2(flow*3.7+.034*billow,1.74*x-1.71*t)).r;
	float fray = texture(field,vec2(flow*7.7+.029*grain,1.95*x-1.81*t)).r;
	float fold = texture(field,vec2((y-.073*t)*3.27,x*1.55-.87*t+.54*side)).r;
	float ridge = smoothstep(.33,1.,.57*billow+.35*grain+.405*fray);
	float shreds = texture(wisps,vec2(6.13*along+.043*billow-.21*t,1.11*x-.97*t)).r;
	float inside = .048*(fold-.5)+.019*wind+.028*(fuel-.5)+.014*(grain-.38);
	float taper = smoothstep(.005,.209,y);
	float width = (.015+.013*taper+.015*turn+.02*crown)*(1.-.33*hollow)*mix(1.124,.823,side);
	float pulse_in = smoothstep(.18,.81,.64*fold+.33*grain+.17*fuel);
	// Let the same crest reach higher up the flank after it crosses the
	// elbow. It erodes the inside lip on arrival; a second tongue enters
	// from the arm and cools on contact. No radial reversal at the join.
	float shoulder = smoothstep(.19,.31,y)*(1.-smoothstep(.436,.534,y));
	float pocket = smoothstep(.38,.85,.69*fold+.41*grain+.21*fray);
	float peel = shoulder*(.027*pocket-.01+.01*arrival+.006*side);
	float inner = smoothstep(-1.61*width,-.13*width,dx-inside-peel);
	float ray = smoothstep(.36,.95,.67*shreds+.47*fray+.24*billow);
	float spray = .003+.017*contact+.016*(billow-.46)+.051*ridge*ridge+.33*peel;
	spray += .056*ray*ray;
	float split = .014*(grain-.34)+.019*(fray-.5);
	float outer = 1.-smoothstep(-.009,.86*width+spray,dx-split);
	float heat = inner*outer;
	float burn = inner*(1.-smoothstep(-.003,.63*width+.62*spray,dx-.72*split));
	// Thin the inside when the front tears. Keep a narrow stream flowing
	// through the waist, even as its outer spray separates.
	float flow_center = .01*wind+.61*inside+.49*peel+.65*split;
	float thread = 1.-smoothstep(.002,.034,abs(dx-flow_center));
	thread *= (.34+.32*side)*(1.-hollow)*smoothstep(.07,.21,y)*(1.-turn);
	heat = max(heat,thread*.87);
	burn = max(burn,thread*.89);
	float fringe = inner*smoothstep(-.008,.03,dx)*(1.-smoothstep(.018,width+spray+.071,dx));
	float billowing = (.427+.73*pulse_in+.22*billow+.19*contact);
	float root = smoothstep(.002,.112,y+.019*wind-.015*fold);
	float tip = 1.-smoothstep(.761,.894,h-.035*grain);
	float live = root*depth*tip*(1.-.45*hollow);
	float chase = max(travelling_fold(dx,newest-delay),travelling_fold(dx,older-delay));
	float tongue = shoulder*chase*smoothstep(.2,.92,.83*billow+.61*grain);
	heat += .39*tongue;
	burn += .27*tongue;
	heat = (heat*billowing+.124*fringe)*live;
	burn = clamp(burn*1.53*billowing*live,0.,1.);
	// A warm backlight through the middle, kept behind the silhouette.
	float back = 1.-smoothstep(-.119,-.01,p.z);
	float mist = back*(1.-smoothstep(-.123,.005,dx))*tip;
	mist *= (.104+.071*fuel+.042*wind)*smoothstep(.013,.286,y);
	float alpha = .49*heat + mist;
	vec3 rgb = mix(vec3(1.24,.695,.117),vec3(1.16,1.04,.65),burn)*.516*heat;
	rgb += vec3(.96,.483,.051)*mist;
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
		vec4 volume = mantle(local,t,height)*power;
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
