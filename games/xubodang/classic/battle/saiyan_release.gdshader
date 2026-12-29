// Independently timed tongues in front of the shins and behind the body.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float seconds;
uniform float gain_time;
uniform float facing;
uniform vec2 release_age;
uniform vec2 previous_age;
uniform float launch;
uniform float previous_lift;
uniform vec4 boot_age;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D wisps : filter_linear,repeat_enable;
varying vec4 jet;
varying vec4 crest_shape;

void vertex() {
	float t = seconds-gain_time;
	float id = VERTEX.z;
	// First two groups share seeds. When a new jet comes up, the old
	// one finishes travelling on its own strip without snapping back.
	float lane = mod(id+step(24.,id)*4.,8.);
	float side = mod(id,2.);
	float sign_x = 2.*side-1.;
	float k = fract(.618034*lane+.021);
	float depth = fract(.317*lane+.373);
	float u = UV.x;
	float wave = textureLod(field,vec2(.139*lane,u*.58-t*1.52),0.).r;
	float charge = smoothstep(-.618,-.452,t)*(1.-.7*smoothstep(-.36,-.04,t));
	float plume = smoothstep(-.016,.083,t);
	float reach = 0.;
	float lift = 0.;
	float x = 0.;
	float half_width = 0.;
	float strength = 0.;
	float z = -.048-.102*depth;
	float curl = 0.;
	crest_shape = vec4(0.);
	if (id<16.) {
		vec2 ages = mix(release_age,previous_age,step(8.,id));
		float age = mix(ages.x,ages.y,side);
		float seed = fract(floor(seconds*30.-age+.501)*.381966+.438*side);
		float phase = fract(seconds*(3.22+.82*depth)+k*.56+.29*sign_x);
		float live = smoothstep(0.,.14,phase)*(1.-smoothstep(.58,1.,phase));
		float foot = (.096+.112*fract(.431*id+seed))*.74;
		float low = .021*phase+u*.21*charge*(.7+.54*seed);
		float thin = (.01+.018*depth)*(.57+.69*wave)*(1.-.83*u);
		// Each strip carries the whole fold, including the return under the
		// tip. Its leading edge is never clipped by the last mesh segment.
		float fork = step(2.,mod(lane,4.));
		float arm = step(4.,lane);
		float wake = clamp(age-.57*fork-.51*side*arm,0.,6.6);
		float flight = smoothstep(.14,mix(5.71,4.92,arm),wake);
		float rise = smoothstep(.03,1.38,wake);
		float lose = smoothstep(2.48,mix(6.15,4.93,arm),wake);
		float delay = smoothstep(2.12,6.28,wake);
		if (lane<4.) {
			float root = .003+.021*fork+.147*delay;
			reach = (.14+.064*seed+.042*fork)*(.58+.44*rise)*(1.-.31*delay);
			lift = root+u*reach;
			x = .063+.044*fork+(.168+.036*depth)*smoothstep(.012,4.16,wake);
			half_width = .067+.026*k;
			strength = rise*(1.-lose)*(.66+.18*depth);
		} else {
			float root = .024+.023*fork+.179*smoothstep(.55,4.66,wake);
			reach = (.162+.093*seed-.018*fork)*(.42+.63*rise)*(1.-.12*lose);
			lift = root+u*reach;
			float peel = (1.-side)*smoothstep(.13,1.45,wake)*(1.-smoothstep(2.04,3.33,wake));
			x = .052+.239*flight+.042*fork+peel*(.045+.012*fork);
			half_width = .077+.027*seed-.016*peel;
			strength = rise*(1.-lose)*(.50+.43*seed)*(1.-.32*fork);
			strength *= .78+.43*smoothstep(.19,.65,flight)+peel*(.182*fork-.11);
		}
		curl = plume;
		crest_shape = vec4(seed,wake,arm,fork);
		x = mix(foot+low*(.245*k-.114),x,plume);
		lift = mix(low,lift,plume);
		half_width = mix(thin,half_width,plume);
		strength = mix(.81*charge*live,strength,plume);
	} else {
		// The burst crossing the belt and the next low jets overlap. Offset
		// the two ankles in both time and depth so the boots can clear.
		float front_id = id-16.;
		float belt = 1.-step(4.,front_id)+step(12.,front_id);
		float pair = step(8.,front_id);
		float fork = step(2.,mod(front_id,4.));
		vec2 boots = mix(boot_age.xy,boot_age.zw,pair);
		float age = mix(mix(boots.x,boots.y,side),mix(launch,previous_lift,pair)+.5,belt)-.24*fork;
		float seed = fract(floor(seconds*30.-age+.5)*.38+lane*.283);
		float root = mix(.001+.029*age+.066*max(0.,age-1.)+.007*fork,.104*age,belt);
		float live = smoothstep(.0,.47,age)*(1.-smoothstep(1.65,3.89,age));
		float ankle = .075+.021*fork+.010*sign_x-.05*smoothstep(.6,3.62,age);
		x = mix(ankle,.024+.054*k,belt);
		x += (.011+.008*k)*u*sin(4.*u+.52*age+k)+.013*(wave-.5);
		reach = mix(.136+.071*seed,.122+.091*depth,belt);
		lift = root+u*reach;
		half_width = mix(.031+.012*k,.045+.018*depth,belt)*(1.-.60*u)*(.78+.42*wave);
		strength = live*plume*mix(.795,.48,belt)*(1.-smoothstep(.139,.362,lift));
		z = .068+.082*depth;
	}
	VERTEX = vec3(facing*sign_x*(x+(2.*UV.y-1.)*half_width),lift,z);
	jet = vec4(strength*(1.-smoothstep(2.49,2.64,t)),k,lift,curl);
}

void fragment() {
	float u = UV.x;
	float v = u*.39-1.93*seconds;
	float grain = texture(wisps,vec2(jet.y+.17*UV.y,v)).r;
	float beat = texture(field,vec2(.31*UV.y+jet.y,v*.8)).r;
	float edge = abs(2.*UV.y-1.+.26*(beat-.5));
	float taper = smoothstep(.32,1.,u);
	float crest = (.84+.18*grain+.16*beat)-edge-.54*taper;
	float band = smoothstep(-.18,.56,crest)*(1.-smoothstep(.54,1.,edge));
	float hot = smoothstep(.17,.91,crest+.17*grain)*smoothstep(.03,.51,u);
	float a = band*smoothstep(.0,.274,u)*(1.-smoothstep(.59,1.,u));
	if (jet.w>0.) {
		float seed = crest_shape.x;
		float age = crest_shape.y;
		float arm = crest_shape.z;
		float fork = crest_shape.w;
		float x = 2.*UV.y-1.;
		float flow = .37*seed+.048*age+.41*jet.y;
		float line = texture(wisps,vec2(.28*x+flow,u*.21-.19*age)).r;
		float fall = smoothstep(1.76,4.4,age);
		// Two sides of a breaking wave. One descends nearly vertically,
		// the other peels back over the wrist, then breaks off.
		float fleck = texture(field,vec2(1.26*x+flow,.76*u-.18*age)).r;
		float tip = .18*sin(2.7*seed+.9*age)+.19*arm-.27*fork;
		float dx = x-tip-.17*(beat-.5)-.148*(line-.5)-.057*(fleck-.5);
		float slope = mix(.89+.38*seed,.69+.31*fork,arm);
		float peak = .789-.079*fork+.064*grain+.087*(fleck-.5);
		float crest_y = peak-slope*max(-dx,0.)-(1.62+.42*seed)*max(dx,0.);
		float dist = crest_y-u;
		float span = .27+.18*line+.15*seed-.23*fall-.079*arm;
		float sheet = smoothstep(-.154,.15,dist)*(1.-smoothstep(.17*span,span+.084,dist));
		float down = exp(-11.*abs(dx-.24+.34*u-.17*fork));
		float tail = (1.-smoothstep(.04,.74,abs(dx)))*(.35+.34*grain+.48*line);
		tail *= (1.-smoothstep(.13,.24,u-crest_y))*smoothstep(.0,.37,u);
		float lace = max(sheet,down*(1.-smoothstep(.56,.91,u)));
		float broken = max(lace*(.78+.46*line),tail*(1.-.77*fall)*(1.-.15*arm))*(.64+.54*fleck);
		broken *= smoothstep(.01,.32,u)*(1.-smoothstep(.66,.99,abs(x)));
		a = mix(a,broken,jet.w);
		hot = mix(hot,clamp(.31+.48*lace+.29*line-.23*fall,0.,1.),jet.w);
	}
	a *= (.80+.26*grain)*smoothstep(.0,.016,jet.z)*jet.x;
	vec3 rgb = mix(vec3(1.27,.57,.014),vec3(1.33,1.05,.162),hot);
	ALBEDO = transported(rgb*a);
	ALPHA = a*.91;
}
