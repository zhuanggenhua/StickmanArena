shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 events;

// A rigid luminous extension in the blade plane, driven by the two grip sockets.
// The inner facet and the thin reflected edge share the same vanishing point.
uniform vec3 hand;
uniform vec3 tip;
varying float build;
varying float slash;

void vertex() {
	float tick = events.x*60.0;
	build = smoothstep(24.,42.,tick)*(1.-smoothstep(79.,83.,tick));
	slash = smoothstep(68.,78.,tick);
	vec3 axis = normalize(tip-hand);
	vec3 side = normalize(cross(axis, vec3(0.,0.,1.)));
	float len = length(tip-hand);
	float start = 17.;
	float reach = len + build*(154. + 65.*slash);
	float w = 9.+build*(25.+10.*slash);
	VERTEX = hand + axis*mix(start,reach,UV.x) + side*(UV.y*2.-1.)*w*2.6;
	VERTEX.z += 4.0*sign(MODELVIEW_MATRIX[2].z);
}
void fragment(){
	float t = events.x;
	float u = UV.x;
	float v = (UV.y*2.-1.)*2.6;
	float sweep = 2.*abs(fract(u*2.43-t*4.1)-.5);
	float fracture = sin(u*22.+4.*sin(t*13.))*sin(u*39.-t*21.);
	float edge = (.23+.76*pow(u,.74))*(1.-smoothstep(.84,1.,u));
	float x = v/max(edge,.001);
	float s = abs(x);
	float fade = smoothstep(.28,.58,t)*(1.-smoothstep(.02,.19,events.y));
	float hot = 1.-smoothstep(.51,.54,abs(x+.15));
	float thin = 1.-smoothstep(.045,.068,abs(x-.72));
	float rim = 1.-smoothstep(.89,1.,s);
	float part = abs(fract(u*2.31-t*2.+.66*s)-.5);
	float shards = smoothstep(.41,.94,fracture+.3*sweep)*(1.-smoothstep(.035,.08,part))*(1.-smoothstep(1.08,1.48,s));
	float flare = exp(-abs(s-1.)*3.2);
	vec3 ink = mix(vec3(.89,.24,.002),vec3(1.,.63,.003),rim);
	ink = mix(ink,vec3(1.14,1.10,.91),max(max(hot,thin),shards));
	float glint = (1.-smoothstep(.0,.13,abs(u-fract(t*2.75))))*.19;
	ALBEDO = transported(ink*(.91+glint+.059*build+.056*slash));
	ALPHA = fade*clamp(rim+flare*.27+shards,0.,1.)*smoothstep(0.,.038,u);
}
