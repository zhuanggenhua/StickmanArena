// 141. Vertical, short-lived jets rising independently from the ground.
// Local mesh coordinates are in the same units as the main flame volume.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float seconds;
uniform float gain_time;
uniform float facing;
uniform vec2 jets;
uniform float launch;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D wisps : filter_linear,repeat_enable;
varying vec3 jet;

void vertex() {
	float t = seconds-gain_time;
	float id = VERTEX.z;
	float k = fract(id*.618034+.021);
	float depth = fract(id*.317+.373);
	float front = step(17.,id);
	float side = mod(id,2.)*2.-1.;
	float group = mix(jets.x,jets.y,step(0.,side));
	float beat = seconds*(3.22+.82*depth)+k*.56+.29*side;
	float seed = fract(floor(beat)*.381966+id*.439);
	float phase = fract(beat);
	float charge = smoothstep(-.618,-.452,t)*(1.-.7*smoothstep(-.36,-.04,t));
	float plume = smoothstep(-.016,.083,t);
	float u = UV.x;
	float wave = textureLod(field,vec2(.139*id,u*.62-t*2.1),0.).r;
	float x;
	float lift;
	float strength;
	float half_width;
	if (front<.5) {
		// Fans beside the waist flare in separated groups. A fast rising
		// base carries them past the knees, leaving a gap at ground level.
		float live = smoothstep(0.,.14,phase)*(1.-smoothstep(.58,1.,phase));
		float reach = mix(.21*charge,.13+.247*group,plume);
		lift = u*reach*(.70+.54*seed)+phase*(.021+.179*plume);
		float foot = (.096+.112*fract(.431*id+seed))*(.74+.26*plume);
		x = side*(foot+lift*(.245*k-.114))+.016*(wave-.5);
		half_width = (.014+.024*depth+.009*group)*(.62+.66*wave)*(1.-.84*u);
		strength = live*mix(.81*charge,.073+.949*group,plume);
	} else {
		// One discrete front burst. The foot, thigh and belt must light
		// in that order, with the ground visible again after the launch.
		float age = clamp(launch+.397-.27*k,0.,4.);
		float live = smoothstep(0.,.14,age)*(1.-smoothstep(1.44,3.54,age));
		lift = .096*age+u*(.127+.09*depth)*(.76+.51*wave);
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
	a *= smoothstep(0.,.22,UV.x)*smoothstep(.0,.028,jet.z)*jet.x*.67;
	vec3 rgb = mix(vec3(1.112,.507,.022),vec3(1.23,.963,.3),smoothstep(.01,.69,body));
	ALBEDO = transported(rgb*a);
	ALPHA = a;
}
