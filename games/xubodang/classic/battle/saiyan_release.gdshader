// 141. Arm wakes and low, rising tongues move with each release.
// Local mesh coordinates are in the same units as the main flame volume.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float seconds;
uniform float gain_time;
uniform float facing;
uniform vec2 release_age;
uniform vec2 previous_age;
uniform float launch;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D wisps : filter_linear,repeat_enable;
varying vec3 jet;

void vertex() {
	float t = seconds-gain_time;
	float id = VERTEX.z;
	// The same strip moves from newest to previous on the next release.
	// Keep its seed and texture coordinates across that hand-off.
	float lane = (id<8. && t>-.016) ? mod(id,4.) : id;
	float k = fract(lane*.618034+.021);
	float depth = fract(lane*.317+.373);
	float front = step(17.,id);
	float side = mod(id,2.)*2.-1.;
	float age_body = mix(release_age.x,release_age.y,step(0.,side));
	float beat = seconds*(3.22+.82*depth)+k*.56+.29*side;
	float seed = fract(floor(beat)*.381966+id*.439);
	float phase = fract(beat);
	float charge = smoothstep(-.618,-.452,t)*(1.-.7*smoothstep(-.36,-.04,t));
	float plume = smoothstep(-.016,.083,t);
	float u = UV.x;
	float wave = textureLod(field,vec2(.139*lane,u*.62-t*2.1),0.).r;
	// One length per strip keeps successive vertices in order. Local
	// turbulence can bend and taper a tongue without folding its tip.
	float reach_noise = textureLod(field,vec2(.139*lane,.37-t*1.7),0.).r;
	float x;
	float lift;
	float strength;
	float half_width;
	if (front<.5) {
		// Flickers travel with the wake of the gas leaving the body.
		// At the edge they bend upward, break apart and die off.
		float age = clamp(age_body-.96*k,0.,5.4);
		float flight = smoothstep(-.6,5.4,age);
		float group = smoothstep(.09,1.22,age)*(1.-smoothstep(2.5,5.25,age));
		float live = smoothstep(0.,.14,phase)*(1.-smoothstep(.58,1.,phase));
		float reach = mix(.21*charge,.14+.11*k+.06*flight,plume);
		lift = u*reach*(.70+.54*seed)+mix(.021*phase,.012+.156*flight,plume);
		float foot = (.096+.112*fract(.431*id+seed))*.74;
		float arc = .066+.044*depth+.179*flight-.033*u*u+.025*sin(u*5.+4.*k+age);
		x = side*mix(foot+lift*(.245*k-.114),arc,plume)+.02*(wave-.5);
		half_width = (.010+.018*depth+.006*group)*(.57+.69*wave)*(1.-.83*u);
		strength = mix(.81*charge*live,(.37+.39*live)*group,plume);
		// Lower forks race out from the boots. Keep the last release
		// visible under the new one as it curls up off the ground.
		if (id<8. && t>-.016) {
			float old = mix(previous_age.x,previous_age.y,step(0.,side));
			float wake = clamp(mix(age_body,old,step(4.,id))-.51*k,0.,6.4);
			float advance = smoothstep(.05,5.9,wake);
			float rise = smoothstep(.17,3.2,wake);
			float flare = smoothstep(.12,1.18,wake)*(1.-smoothstep(4.5,6.4,wake));
			float root = .002+.022*k+.066*smoothstep(3.72,6.4,wake);
			float toe = .095+.046*k+(.085+.038*depth)*advance;
			float reach_up = (.14+.165*k)*(.43+.61*rise)*(.81+.34*reach_noise);
			lift = mix(lift,root+u*reach_up,plume);
			float bend = u*(.041+.018*depth)*sin(1.8+u*3.1-.65*wake+depth);
			x = mix(x,side*(toe+bend+.023*(wave-.5)),plume);
			half_width = mix(half_width,(.020+.020*depth)*(.75+.44*wave)*(1.-.78*u),plume);
			strength = mix(strength,flare*(.69+.33*k),plume);
		}
	} else {
		// One discrete front burst. The foot, thigh and belt must light
		// in that order, with the ground visible again after the launch.
		float age = clamp(launch+.397-.27*k,0.,4.);
		float live = smoothstep(0.,.14,age)*(1.-smoothstep(1.44,3.54,age));
		lift = .096*age+u*(.127+.09*depth)*(.76+.51*reach_noise);
		x = side*(.021+.095*fract(.621*id)+.014*side+.058*lift)+.032*(wave-.5);
		half_width = (.028+.035*depth)*(.62+.66*wave)*(1.-.83*u);
		strength = live*plume*(.54+.24*depth);
	}
	float z = mix(-.042-.108*depth,.068+.082*depth,front);
	VERTEX = vec3(facing*(x+(2.*UV.y-1.)*half_width),lift,z);
	strength *= 1.-front*smoothstep(.287,.364,lift);
	jet = vec3(strength*(1.-smoothstep(2.49,2.64,t)),k,lift);
}

void fragment() {
	float v = UV.x*.47-2.31*seconds;
	float braid = texture(wisps,vec2(jet.y+.18*UV.y,v)).r;
	float hot = texture(field,vec2(.44*UV.y+jet.y,v*.91)).r;
	float ridge = abs(2.*UV.y-1.)+.51*UV.x;
	float body = .63+.63*braid+.31*hot-ridge;
	float a = smoothstep(-.07,.44,body)*(1.-smoothstep(.42,.98,UV.x));
	a *= 1.-smoothstep(.72,1.,abs(2.*UV.y-1.));
	a *= smoothstep(0.,.22,UV.x)*smoothstep(.0,.028,jet.z)*jet.x*.67;
	vec3 rgb = mix(vec3(1.112,.507,.022),vec3(1.23,.963,.3),smoothstep(.01,.69,body));
	ALBEDO = transported(rgb*a);
	ALPHA = a;
}
