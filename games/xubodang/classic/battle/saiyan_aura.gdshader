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

// A packet moves in one direction. The next packet overlaps the tail of
// the previous one. No term survives the end of its lifetime.
vec2 closing_spray(float age, float dx, float width, float spray, float split, float roll) {
	float live = smoothstep(.0,.50,age)*(1.-smoothstep(.90,1.55,age));
	float opening = smoothstep(.0,.54,age);
	float travel = mix(-.046,-.009,opening)+.025*smoothstep(.51,1.52,age);
	float offset = dx-travel*(1.-.43*roll);
	float hot_width = width*(.84+.16*opening);
	float inside = smoothstep(-1.69*hot_width,-.18*hot_width,offset);
	float torn = offset-split;
	float reach = .93*hot_width+spray*smoothstep(.1,.77,age);
	float heat = inside*(1.-smoothstep(-.012,reach,torn));
	float burn = inside*(1.-smoothstep(-.003,.68*reach,torn));
	float haze = inside*smoothstep(-.012,.036,torn)*(1.-smoothstep(.012,reach+.097,torn));
	haze *= 1.-smoothstep(.59,1.2,age);
	return vec2(heat+.14*haze,burn)*live;
}

// The leading fold passes the knee, then the elbow, then joins the outer
// spray. Its head and root move at different speeds. Old folds travel on
// when the next one lights up by the boots.
vec2 rising_fold(float age, float x, float y, float side, float z, float seed) {
	if (age < .01 || age >= 5.6 || y>.49 || z>.02 || z<-.204) return vec2(0.);
	float drift = smoothstep(.08,4.91,age);
	float radius = .059+.239*drift+.024*side*pulse(age,.5,2.25,3.86);
	float level = .012+.067*age-.019*side;
	float col = x-radius;
	float rise = y-level;
	vec2 uv = vec2(col*3.04+side*.63+z*.61, rise*3.24+.18*seed-.062*age);
	float n = texture(field,uv).r;
	float strand = texture(wisps,vec2(4.84*col+seed+.41*rise,1.85*rise-.15*age)).r;
	float life = smoothstep(.08,1.48,age)*(1.-smoothstep(3.23,5.57,age));
	float bend = rise*(.08+.43*drift)+.016*(n-.5);
	float spread = .027+.024*seed+.031*strand;
	float v = (col-bend)/spread;
	float top = .011+.049*strand+.039*n-.047*abs(v-.22);
	float edge = top-rise;
	float tongue = smoothstep(-.028,.026,edge)*(1.-smoothstep(.024,.111,edge));
	float intensity = tongue*(1.-smoothstep(.22,1.10,abs(v)))*life;
	intensity *= (.72+.44*n)*(1.-smoothstep(.02,.105,abs(z+.081)));
	// The tip peels away above the fist while the lower fork is still
	// at the knee. Stagger the two on the leading and trailing arms.
	float curl_age = age-.42*side;
	float flight = smoothstep(.12,4.52,curl_age);
	float head = .069+.249*flight;
	float gap = x-head+.013*(n-.5);
	float crest = .195+.067*seed+.081*flight+.027*strand;
	float dist = crest-y-.62*abs(gap)-.49*max(0.,gap);
	float flare = smoothstep(-.014,.019,dist)*(1.-smoothstep(.009,.059,dist));
	float hook = 1.-smoothstep(.006,.036,abs(gap-.019+.2*dist-.083*seed*flight));
	float loft = max(flare,hook*smoothstep(.0,.05,dist)*(1.-smoothstep(.05,.14,dist)));
	loft *= (1.-smoothstep(.031,.074,abs(gap)))*pulse(curl_age,.19,1.71,4.21);
	loft *= 1.-smoothstep(.012,.092,abs(z+.092));
	// Light starts behind the forearm. Stretch the leading fold away
	// from the torso while the trailing part peels off the wrist.
	float sweep = smoothstep(-.12,3.98,age);
	float reach = .089+.209*sweep;
	float root = .031+.246*smoothstep(.91,4.,age);
	float u = (x-root)/max(.018,reach-root);
	float fling = smoothstep(.08,.91,age)*(1.-smoothstep(1.68,3.82,age));
	float line = .089+.022*seed+.103*sweep+u*(.057+.047*seed)
		+.023*sin(5.7*u+age+4.61*seed)+.032*(n-.5);
	float tail = abs(y-line)/(.028+.051*strand+.025*(1.-sweep));
	float foil = (1.-smoothstep(.03,1.,tail))*smoothstep(-.13,.35,u)*(1.-smoothstep(.54,1.17,u));
	foil *= fling*(1.-smoothstep(.006,.079,abs(z+.049)));
	return max(foil*vec2(.94,1.24),max(intensity*vec2(.47,.59),loft*vec2(.62,.84)));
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
	float middle = mix(waist.x-.064,waist.y,side);
	float extent = mix(flanks.x-.04,flanks.y,side);
	float radius = mix(.204,.579*middle,smoothstep(-.064,.291,h));
	radius = mix(radius,.577*extent+.012*side*pulse(h,.365,.45,.55),high);
	// Above the hair, turn the flow inwards and broaden its broken crown.
	float turn = smoothstep(.535,.863,h+.044*wind);
	float crown = smoothstep(.60,.79,h);
	radius -= .125*turn+.037*crown;
	radius += .028*wind*turn+.039*turn*(fuel-.4)+.024*turn-.016*pulse(h,.527,.617,.695);
	radius *= mix(.39,1.,surge)+.092*kick;
	float hollow = (1.-side)*shoulder_release*pulse(y,.308,.391,.508);
	float newest = mix(release_age.x,release_age.y,side);
	float older = mix(previous_age.x,previous_age.y,side);
	float delay = 3.35+1.81*smoothstep(.16,.41,y);
	float arrival = max(pulse(newest,delay-1.49,delay,delay+1.62),
		pulse(older,delay-1.49,delay,delay+1.62));
	float contact = arrival*pulse(y,.058,.249,.55);
	// Gas catching the side is swept out and cools before another
	// discharge arrives. The upper and lower sections vent separately.
	float vent = side*pulse(h,.217,.36,.505);
	float eject = arrival-.47;
	float dx = x-radius+.39*p.z*p.z+.054*hollow-vent*(.003+.012*eject);
	// A sheared coordinate follows the direction of travel. Coarse
	// packets split into smaller, faster filaments at their leading edge.
	float beat = mix(waves.x,waves.y,side);
	float tilt = .26+.31*smoothstep(.035,.365,y)+.41*smoothstep(.376,.725,y);
	float along = y-(x-.31)*tilt+.022*wind;
	float crest = smoothstep(.426,.682,y);
	along += crest*(.055*p.z+.023*(fuel-.4));
	float flow = along+.021*wind-.025*beat+.032*side+.052*p.z;
	float billow = texture(field,vec2(flow*2.5,1.26*x-1.28*t+.26*p.z)).r;
	float grain = texture(wisps,vec2(flow*3.7+.034*billow,1.74*x-1.71*t)).r;
	float fray = texture(field,vec2(flow*7.7+.029*grain,1.95*x-1.81*t)).r;
	float fold = texture(field,vec2((y-.073*t)*3.27,x*1.55-.87*t+.54*side)).r;
	float ridge = smoothstep(.33,1.,.57*billow+.35*grain+.405*fray);
	float shreds = texture(wisps,vec2(6.13*along+.043*billow-.21*t,1.11*x-.97*t)).r;
	float taper = smoothstep(.005,.209,y);
	float foot = 1.-smoothstep(.061,.154,h);
	float width = (.019+.01*taper+.008*foot+.042*turn+.025*crown+.02*pulse(h,.53,.629,.72))
		*(1.-.38*hollow)*mix(1.134,.81,side)*(1.-.16*vent);
	float ray = smoothstep(.36,.95,.67*shreds+.47*fray+.24*billow);
	float spray = .003+.013*contact+.016*(billow-.46)+.038*ridge*ridge+.058*ray*ray;
	spray *= 1.-.36*vent*(1.-arrival);
	float split = .012*(grain-.34)+.012*(fray-.5);
	float shear = .014*(fold-.5)+.012*wind+.013*(fuel-.5);
	float root = smoothstep(.002,.122,y+.019*wind-.015*fold);
	float tip = 1.-smoothstep(.766,.909,h-.042*grain);
	float phase = beat-.29*smoothstep(.118,.364,y)-.54*smoothstep(.314,.743,y);
	phase += (1.-side)*(.14*wind+.235*(billow-.5));
	phase += .139*wind+.121*(fold-.5)+.065*grain;
	float age = fract(phase);
	vec2 front = closing_spray(age,dx-shear,width,spray,split,turn)
		+ closing_spray(age+1.,dx-shear,width,spray,split,turn);
	float live = root*depth*tip*(1.-.52*hollow);
	live *= 1.-.305*(1.-side)*smoothstep(.52,.94,fold)*smoothstep(.15,.38,y);
	// The part overtaken by the pulse thins out behind the leading edge.
	float cool = 1.-smoothstep(.0,.29,min(age,1.-age));
	live *= 1.-.34*vent*cool;
	float brightness = .749+.30*billow+.197*fold+.109*contact+.126*vent*eject;
	float heat = front.x*brightness*live;
	float burn = min(1.,front.y*1.58*brightness*live);
	// A hot crest pales briefly as it catches up, then cools to amber.
	// Carry that highlight from the inner lip towards the torn edge.
	float flash = pulse(age,.10,.53,.99);
	float shock = dx-mix(-.041,.046,age);
	float white = flash*(1.-smoothstep(.009,.047,abs(shock-split)))*smoothstep(.29,.68,billow);
	float frame = seconds*30.+.501;
	vec2 rising = rising_fold(newest,x,y,side,p.z,fract(.618*floor(frame-newest)))
		+ rising_fold(older,x,y,side,p.z,fract(.618*floor(frame-older)));
	heat = max(heat,rising.x);
	burn = max(burn,rising.y);
	// A warm backlight through the middle, kept behind the silhouette.
	float back = 1.-smoothstep(-.119,-.01,p.z);
	float mist = back*(1.-smoothstep(-.123,.005,dx))*tip;
	mist *= (.104+.071*fuel+.042*wind)*smoothstep(.013,.286,y);
	// The foot of the spray spreads over the ground as the next fold
	// lifts off. Keep this amber light below the white-hot flank.
	float sweep = max(pulse(newest,.31,2.41,5.62),pulse(older,.31,2.41,5.62));
	float base = y-.026*wind-.011*(grain-.5);
	float skirt = smoothstep(-.018,.018,base)*(1.-smoothstep(.027,.119,base));
	float run = x-.67*base-.029*sweep-.014*wind;
	float footlight = smoothstep(.034,.109,run)*(1.-smoothstep(.187,.304,run));
	footlight *= back*skirt*(.146+.093*sweep+.06*billow)*surge;
	float alpha = .49*heat + mist+.95*footlight;
	float cream = .555-.21*foot+.192*smoothstep(.464,.747,h)+.137*white*(1.-turn);
	vec3 rgb = mix(vec3(1.24,.68,.113),vec3(1.16,1.026,cream),burn)*.516*heat;
	rgb += vec3(.96,.483,.051)*mist+vec3(1.01,.658,.186)*footlight;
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
