shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"

uniform vec2 center;
uniform vec3 origin;
uniform vec3 destination;
uniform vec3 front;
uniform vec4 events;
uniform float mode;
varying vec2 floor_point;

void vertex() {
	floor_point = VERTEX.xz + center;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.11369,.13787));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
float cloud(vec2 p) {
	return .58*noise(p)+.30*noise(p*2.11+12.0)+.12*noise(p*4.33-7.0);
}
float bell(float x) { return exp(-x*x); }
void fragment() {
	vec2 p = floor_point;
	float t = events.x;
	float age = events.z;
	float a = events.y;
	float charge = smoothstep(.22,1.18,t)*(1.0-smoothstep(.07,.54,a));
	float rush = smoothstep(.0,.085,a)*(1.0-smoothstep(.30,.74,age));
	float hit = mode > 0.0 ? smoothstep(-.001,.036,age)*(1.0-smoothstep(.15,1.03,age)) : 0.0;
	float r = length(p);
	float spin = t*1.9;
	vec2 field = p*.024 + vec2(cos(spin),sin(spin))*1.6;
	float swirl = cloud(field + 1.8*noise(p*.012-r*.018+t*1.8));
	float crest = r-(163.0-59.0*charge+20.0*swirl);
	float distortion = (swirl-.5)*32.0;
	float rev = fract(1.74*t + .16*swirl);
	float ring = bell((r-159.0*(1.0-rev)+distortion)/5.5)*sin(rev*PI);
	float flecks = smoothstep(.35,.74,swirl);
	float pool = (.38+swirl*.49)*bell(r/110.0);
	pool += (.86*bell(crest/6.0)+.55*bell(crest/24.0)+.49*ring)*flecks;
	// A pressure ripple rolls out from the planted foot at release.
	float stomp = a+.07;
	float wave = bell((r-34.0-517.0*stomp+distortion*.55)/6.0);
	wave *= smoothstep(.0,.04,stomp)*(1.0-smoothstep(.09,.48,stomp));
	vec3 color = vec3(1.0,.53,.046)*(pool*charge+wave*flecks);
	color += vec3(1.0,.89,.43)*charge*flecks*bell(crest/3.0);

	// A separate tide rolls away from the planted feet before the sword drops.
	float rise = clamp((t-.848)/.31,0.,1.);
	float shore = r-(62.+289.*(1.-(1.-rise)*(1.-rise)))+distortion*1.7;
	float foam = bell(shore/12.)+bell((shore+21.+24.*swirl)/36.)*.47;
	foam *= smoothstep(.0,.24,rise)*(1.-smoothstep(.24,1.,rise));
	color += vec3(1.14,.96,.64)*foam*(.64+smoothstep(.37,.64,swirl));
	vec2 axis = destination.xz-origin.xz;
	float len = max(1.0,length(axis));
	axis /= len;
	vec2 q = p-origin.xz;
	float along = dot(q,axis);
	float side = abs(dot(q,vec2(-axis.y,axis.x)));
	float advance = distance(front.xz,origin.xz)-along;
	float u = clamp(along/len,0.0,1.55);
	float turbulence = cloud(vec2(.012*(along-a*850.0),side*.039));
	float wake = side-(15.0+87.0*u+34.0*turbulence);
	float prefix = smoothstep(-58.0,21.0,along-len*smoothstep(.32,.72,age));
	float passage = prefix*smoothstep(-26.0,36.0,advance)*rush;
	float ground = bell(side/(38.0+u*74.0))*(.60+1.15*turbulence);
	ground += bell(wake/8.0)*turbulence*.9 + bell(wake/29.0)*.44;
	color += vec3(.43,.27,.023)*passage*ground;

	vec2 d = p-destination.xz;
	float drift = cloud(d*.033+vec2(age*2.57,1.0));
	float radius = length(d)+26.0*(drift-.5);
	float spread = 1.0-exp(-max(age,0.0)*4.6);
	float shock = radius-(mode == 2.0 ? 148.0 : 272.0)*spread;
	float plume = (bell(shock/7.0)+.44*bell(shock/32.0))*smoothstep(.15,.66,drift);
	float core = bell(radius/(88.0+78.0*spread))*(1.48-spread);
	color += hit*(vec3(.91,.71,.18)*plume+vec3(.61,.29,.034)*core);
	ALBEDO = transported(color);
	ALPHA = 1.0;
}
