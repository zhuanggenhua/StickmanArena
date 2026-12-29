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
uniform vec4 rear_shoulder;
uniform vec4 front_shoulder;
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

// A burst starts behind the fighter and spreads as it rises. The thin
// inner fold reaches the previous flame while its outer fringe disperses.
vec2 closing_spray(float age, float dx, float width, float spray, float split, float roll) {
	float travel = smoothstep(.0,.58,age);
	float drift = mix(-.136,-.011,travel)+.035*smoothstep(.53,1.49,age);
	drift -= .019*roll*smoothstep(.36,.95,age);
	float off = dx - drift;
	float fan = width*mix(.44,1.062,smoothstep(.09,.73,age));
	float inner = smoothstep(-1.71*fan,-.16*fan,off);
	float outside = off-split;
	float tip = .95*fan+spray*smoothstep(.16,.84,age);
	float heat = inner*(1.-smoothstep(-.012,tip,outside));
	float hot = inner*(1.-smoothstep(-.003,.766*tip,outside));
	float haze = inner*smoothstep(-.012,.036,outside)*(1.-smoothstep(.012,tip+.097,outside));
	float life = smoothstep(.015,.471,age)*(1.-smoothstep(.965,1.606,age));
	return vec2(heat+.16*haze,hot*smoothstep(.15,.54,age))*life;
}

// Short bursts travel up the back of the arm, curl, then leave two
// unequal streamers. Only the new jet lights the space behind the hand.
float shoulder_fold(float age, float x, float y, float side, float z, float weight) {
	if (weight <= .0 || age <= .0 || age >= 5.0 || z>-.02 || z<-.175 || y<.11) return 0.;
	float seed = fract(floor(seconds*30.-age+.501)*.472136+.31*side);
	float flight = smoothstep(.22,4.72+.57*seed,age);
	float peel = smoothstep(.51,3.97,age);
	float high = (1.-side)*weight;
	float head = .037+.093*high+.163*flight+.061*smoothstep(.0,1.19,age);
	float height = .172+.162*high+.055*seed+.105*smoothstep(.0,1.28,age)+(.178+.028*side)*peel;
	float v = y-height;
	float u = x-head;
	float wind = texture(field,vec2(4.1*u+.57*side,2.9*v-.085*age+.24*z)).r-.5;
	float streak = texture(wisps,vec2(4.8*u+.37*side,.93*v-.13*age)).r;
	float open = smoothstep(.63,2.49,age);
	float d = u-.023*sin(25.*v+age+high+3.*seed)
		- v*(.23+.34*high+.32*seed-.52*open)+.023*wind-.03*z;
	float width = mix(.063,.041,open);
	float fork = .053*smoothstep(.0,.032,abs(d+.022))-.038*smoothstep(.0,.035,abs(d-.007));
	float cap = -.012 + .046*streak+.069*wind+fork*(1.-.67*open);
	float below = cap-v-abs(d)*mix(.82,1.71,open);
	float edge = 1.-smoothstep(.53,1.1,abs(d)/width);
	float flame = smoothstep(-.009,.007,below)*edge;
	float thickness = mix(.119,.007,open)+.014*streak;
	flame *= 1.-smoothstep(.53*thickness,thickness+.019,below);
	float trail = 1.-smoothstep(.002,.021,abs(d-.033+.25*v-.036*wind));
	flame = max(flame,.66*trail*pulse(v,-.19,-.105,-.023));
	// The lower part peels from the arm a beat after the crest.
	float root = x-.043-.14*peel-.042*high;
	float lift = y-.181-.169*peel;
	float blade = root-(.35+.34*seed)*lift-.026*sin(30.*lift+age+4.*seed)-.046*wind;
	float forked = .121+.046*streak-.92*abs(blade);
	float tongue = smoothstep(-.019,.034,forked-lift)*(1.-smoothstep(.026,.131,forked-lift));
	tongue *= (1.-smoothstep(.011,.067,abs(blade)))*pulse(age,.29,1.58,3.43);
	flame = max(flame,mix(.16,.62,side)*tongue);
	float life = smoothstep(.0,.87,age)*(1.-smoothstep(1.64,4.11,age));
	// A second, thinner tongue waits behind the rear elbow. It can still
	// be climbing when the first crest is already breaking at the edge.
	float chase = smoothstep(1.24,4.57,age);
	float tail_x = x-(.109+.133*chase+.018*seed);
	float tail_y = y-(.284+.19*chase);
	float spine = tail_x-.21*tail_y+.026*sin(14.*tail_y+2.1*chase)+.026*wind;
	float peak = .071+.042*streak-.96*abs(spine);
	float shell = peak-tail_y;
	float tip = smoothstep(-.012,.009,shell)*(1.-smoothstep(.014,.062,shell));
	tip *= (1.-smoothstep(.018,.056,abs(spine)))*pulse(age,1.05,2.48,4.63);
	flame = max(flame*life,tip*(1.-side));
	return flame*(1.-smoothstep(.015,.076,abs(z+.073)))*weight;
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

float eject_fold(float age, float x, float y, float wind, float grain, float billow, float fray, float side) {
	if (age <= .27 || age >= 4.41 || y > .57) return 0.;
	// An ejected fold starts bright behind the body and opens through
	// the waist. The tail lifts off and erodes before the next release.
	float flight = smoothstep(.42,4.73,age);
	float sweep_x = .061 + .264*flight;
	float sweep_y = .16+.192*flight;
	float band = y-sweep_y;
	float fork = x-sweep_x-.335*band+.024*wind;
	float seam = fork+.033*sin(26.*band+3.5*flight+.58*side)+.037*(grain-.56);
	float height = .092*fray+.109*billow-.81*abs(fork);
	float curl = height-band;
	float jet = smoothstep(-.026,.021,curl)*(1.-smoothstep(.018,.124,curl));
	jet *= 1.-smoothstep(.005,.048,abs(seam));
	return jet*pulse(age,.27,1.97,4.41);
}

float billow_above_head(float h, float age, float strength) {
	float rise = smoothstep(1.1,5.88,age);
	float top = .411+.245*rise;
	float lobe = pulse(h,top-.141,top,top+.156);
	return strength*lobe*pulse(age,1.32,4.01,6.48);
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
	vec4 shoulders = mix(rear_shoulder,front_shoulder,side);
	float upper_age = shoulders.x;
	float strength = shoulders.y;
	float high = smoothstep(.358,.492,h);
	float middle = mix(waist.x-.064,waist.y,side);
	float extent = mix(flanks.x-.04,flanks.y,side);
	float radius = mix(.204,.579*middle,smoothstep(-.064,.291,h));
	radius = mix(radius,.577*extent+.012*side*pulse(h,.365,.45,.55),high);
	// Above the hair, turn the flow inwards and broaden its broken crown.
	float turn = smoothstep(.535,.863,h+.044*wind);
	float crown = smoothstep(.60,.79,h);
	radius -= .137*turn+.04*crown;
	// Keep the breaking part of the crest below the fight HUD. The top
	// advances up and in, leaving a notch which travels down the flank.
	float overturn = smoothstep(.544,.733,h);
	float crest_phase = mix(waves.x,waves.y,side)*.46 + .41*side;
	float curling = sin(6.283*crest_phase - 18.*h + .59*wind);
	float lip = pulse(h,.472,.643,.795);
	radius -= overturn*(.018+.024*sin(7.44*t+6.*y+side));
	radius -= .028*lip*curling;
	radius += .015*lip*wind;
	radius += .028*wind*turn+.039*turn*(fuel-.4)+.024*turn-.016*pulse(h,.527,.617,.695);
	// After clearing the head, the front jet opens into a broad lobe.
	// Its lower edge breaks away first, leaving the top travelling up.
	float push = side*max(billow_above_head(h,upper_age,strength),
		billow_above_head(h,shoulders.z,shoulders.w));
	radius += push*.039;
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
	float upper = max(shoulder_fold(upper_age,x,y,side,p.z,strength),
		shoulder_fold(shoulders.z,x,y,side,p.z,shoulders.w));
	float vent = side*pulse(h,.146,.351,.551);
	float eject = arrival-.47;
	float dx = x-radius+.39*p.z*p.z+.054*hollow-vent*(.002+.022*eject);
	// A sheared coordinate follows the direction of travel. Coarse
	// packets split into smaller, faster filaments at their leading edge.
	float beat = mix(waves.x,waves.y,side);
	float tilt = .43+.32*smoothstep(.035,.365,y)+.29*smoothstep(.376,.725,y);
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
	width += .018*lip*smoothstep(-.37,.77,curling);
	width += .018*push;
	float ray = smoothstep(.36,.95,.67*shreds+.47*fray+.24*billow);
	float gust = pulse(y,.104,.341,.675);
	float wave = along*10.6+.68*billow+.09*wind-.128*beat;
	float blade = 1.-smoothstep(.025,.356,abs(fract(wave)-.5));
	float spray = .005+.013*contact+.014*(billow-.46)+.032*ridge*ridge+.043*ray*ray;
	spray += blade*gust*(.043+.046*fray);
	spray *= 1.-.76*vent*(1.-arrival);
	spray = mix(spray,.039+.048*ridge,push);
	float split = .013*(grain-.43)+.015*(fray-.55);
	float shear = .014*(fold-.5)+.015*wind+.017*(fuel-.5);
	float root = smoothstep(.002,.122,y+.019*wind-.015*fold);
	float tip = 1.-smoothstep(.766,.909,h-.042*grain);
	float phase = beat+.161-.28*smoothstep(.138,.364,y)-.61*smoothstep(.334,.688,y);
	phase += (1.-side)*(.14*wind+.235*(billow-.5));
	phase += .139*wind+.121*(fold-.5)+.065*grain;
	float age = fract(phase);
	// The hot strip has a softer leading flank than its trailing edge.
	// Fan the advancing gold forward before it burns through to cream.
	float cross = dx-mix(-.193,.01,smoothstep(.0,.71,age));
	float fan = 1.-smoothstep(.004,.064,abs(cross-shear-.041*wind));
	fan *= pulse(age,.045,.342,.637)*pulse(y,.112,.432,.688);
	fan *= .23+.77*smoothstep(.25,.76,billow+.48*wind+.31*shreds);
	vec2 front = closing_spray(age,dx-shear,width,spray,split,turn)
		+ closing_spray(age+1.,dx-shear,width,spray,split,turn);
	float live = root*depth*tip*(1.-.59*hollow);
	live *= 1.+.186*(1.-side)*(1.-hollow)*pulse(y,.045,.197,.364);
	live *= 1.-.19*(1.-side)*smoothstep(.52,.94,fold)*smoothstep(.15,.38,y);
	// The part overtaken by the pulse thins out behind the leading edge.
	float cool = 1.-smoothstep(.0,.29,min(age,1.-age));
	live *= 1.-.56*vent*cool;
	// The old crest tears open in front of the high jet; the emerging
	// tongue fills this gap after it clears the hand.
	float tear = pulse(upper_age,.21,1.59,3.06)*strength;
	float gap = pulse(y,.16+.099*(1.-side),.312+.113*(1.-side),.522+.084*(1.-side));
	live *= 1.-mix(.25,.49,side)*tear*gap*(1.-shoulder_release*(1.-side));
	float brightness = .798+.255*billow+.16*fold+.109*contact+.126*vent*eject;
	float heat = front.x*brightness*live;
	float burn = min(1.,front.y*(1.94-.015*side)*brightness*live);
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
	mist *= (.125+.071*fuel+.042*wind)*smoothstep(.013,.286,y);
	// The foot of the spray spreads over the ground as the next fold
	// lifts off. Keep this amber light below the white-hot flank.
	float sweep = max(pulse(newest,.31,2.41,5.62),pulse(older,.31,2.41,5.62));
	float base = y-.026*wind-.011*(grain-.5);
	float skirt = smoothstep(-.018,.018,base)*(1.-smoothstep(.027,.119,base));
	float run = x-.67*base-.029*sweep-.014*wind;
	float footlight = smoothstep(.034,.109,run)*(1.-smoothstep(.187,.304,run));
	footlight *= back*skirt*(.146+.093*sweep+.06*billow)*surge;
	float amber = fan*back*.157;
	float jet = max(eject_fold(newest,x,y,wind,grain,billow,fray,side),
		eject_fold(older,x,y,wind,grain,billow,fray,side))*back*mix(.11,.58,side);
	float alpha = .43*jet+.86*amber+.49*heat + mist+.95*footlight+.71*upper;
	float cream = .576-.168*foot+.109*smoothstep(.464,.747,h)+.137*white*(1.-turn);
	vec3 rgb = mix(vec3(1.24,.657,.112),vec3(1.16,1.026,cream),burn)*.516*heat;
	rgb += vec3(1.,.461,.044)*mist+vec3(1.01,.658,.186)*footlight;
	rgb += vec3(.954,.652,.088)*upper + vec3(1.03,.597,.036)*amber;
	rgb += vec3(.609,.434,.073)*jet;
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
