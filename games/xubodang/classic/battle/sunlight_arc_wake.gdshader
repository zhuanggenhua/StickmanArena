shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"

// Two banks pulled out of the centreline. Depth-tested smoke must be able
// to hide the paving and the foot of the light, hence ordinary alpha here.
uniform vec4 events;
uniform float mode;
uniform vec3 origin;
uniform vec3 front;
uniform vec3 destination;
uniform float floor_y;

varying vec4 seed;
varying vec4 plume;
varying vec3 clearance;

float dice(float n) {
	vec3 v = fract(vec3(.10821,.11369,.13787)*n);
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float hash2(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.11369,.13787));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}

void vertex() {
	float id = floor(VERTEX.z+.5);
	seed = vec4(dice(id+7.13),dice(id+71.8),dice(id+403.7),dice(id+23.27));
	float age = events.z;
	float bank = seed.y < .5 ? -1.0 : 1.0;
	float side = mode == 2.0 || dice(id+1.34)<.57 ? -1.0 : 1.0;
	// Locate the break relative to the original strike. The sword can
	// recover independently without dragging the wake back with it.
	vec2 axis = normalize(destination.xz+vec2(.001,0.0));
	vec2 lateral = vec2(-axis.y,axis.x);
	float extent = side < 0.0 ? clamp(length(destination.xz)-314.0,98.0,307.0) : 352.0;
	float roll = step(60.0,id);
	float spray = step(111.0,id);
	float onset = .14 + seed.x*.118 + seed.w*.088 + roll*.043;
	float elapsed = max(age-onset,0.0);
	float thrust = 1.0-exp(-elapsed*(5.0+2.6*seed.y));
	float span = (85.0+seed.x*(extent-85.0))*(.68+.32*thrust);
	float strength = mode == 2.0 ? .68 : 1.0;
	float breaker = .75+.25*sin(span*.046+bank*2.2);
	float drift = (17.0+thrust*(60.0+100.0*seed.w)+elapsed*32.0)*strength;
	float height = (22.0+roll*(49.0+64.0*seed.w)+spray*35.0)*breaker*strength;
	float lift = height*thrust*(1.0-.54*smoothstep(.39,.96,elapsed));
	float wind = (spray*53.0+roll*19.0)*thrust;
	vec2 track = destination.xz+axis*(span*side+wind*side)+lateral*bank*drift;
	vec3 p = vec3(track.x,floor_y+lift,track.y);
	vec2 size = mix(vec2(58.0+seed.z*57.0,29.0+seed.y*19.0),
		vec2(36.0+seed.z*39.0,49.0+seed.y*42.0),roll);
	size *= (1.0-.61*spray)*(.34+.79*thrust+.15*elapsed)*strength;
	vec3 right = normalize(vec3(MODELVIEW_MATRIX[0].x,MODELVIEW_MATRIX[1].x,MODELVIEW_MATRIX[2].x));
	float facing = sign(dot(right.xz,axis))*side;
	vec2 shape = UV*size;
	shape.x += shape.y*facing*(.15+seed.w*.44+spray*.68);
	p += right*shape.x + vec3(0,shape.y,0);
	// Protect both silhouettes even in the near bank in an oblique shot.
	clearance = vec3(dot(p-destination,right),dot(p,right),p.y-floor_y);
	float alive = smoothstep(.0,.093,elapsed)*(1.0-smoothstep(.71+.24*seed.y,1.38,age));
	float opacity = mix(.62,.52,roll)*(1.0-.22*spray);
	plume = vec4(elapsed,alive*opacity,facing,roll+spray);
	VERTEX = p;
}

void fragment() {
	if (mode == 0.0 || plume.y < .001 || clearance.z < 0.0) discard;
	float keep = smoothstep(42.0,109.0,abs(clearance.x))*smoothstep(140.0,223.0,abs(clearance.y));
	if (keep < .005) discard;
	float age = events.z;
	float dt = plume.x;
	vec2 p = vec2(UV.x*plume.z,UV.y);
	// Fold the crest over its dark underside. Advect the fine breakup
	// along the lip, with independent flow in the two depth banks.
	float curl = (.56+.54*seed.y)*(1.0-exp(-dt*5.2));
	vec2 field = p*vec2(1.84,1.48)+seed.xy*18.1;
	field.x -= curl*sin(2.7*p.y-dt*2.6) + dt*.49;
	field.y += curl*sin(2.36*p.x+dt*1.79) - dt*.83;
	float broad = cloud(field);
	float chop = cloud(field*2.32+vec2(broad,dt*1.2));
	float spray = cloud(field*5.4+vec2(chop*.7,-dt*2.2));
	float foam = .55*broad+.30*chop+.15*spray;
	float erosion = smoothstep(.67,1.36,age);
	float contour = length(p*vec2(.94,1.0)) + (.5-foam)*.74 + erosion*(1.0-spray)*.37;
	float coverage = (1.0-smoothstep(.665,.875,contour))*(1.0-smoothstep(.87,1.0,max(abs(p.x),abs(p.y))));
	if (coverage < .01) discard;
	float crown = p.y-.18*p.x+(foam-.5)*.78;
	float lit = smoothstep(.12,.67,crown);
	float ridge = smoothstep(.49,.75,contour)*smoothstep(-.13,.45,crown);
	float glint = smoothstep(.44,.75,chop+.21*spray)*ridge;
	float warm = 1.0-smoothstep(.38,1.17,age);
	vec3 shade = mix(vec3(.115,.13,.18),vec3(.39,.41,.47),foam);
	shade += vec3(.27,.116,.024)*warm*smoothstep(-.24,.58,crown);
	vec3 crest = mix(vec3(.74,.76,.77),vec3(1.02,.87,.55),warm);
	vec3 color = mix(shade,crest,lit*(.61+.39*chop));
	color += vec3(1.09,.69,.17)*ridge*(.31+.79*warm);
	color += vec3(1.0,.96,.83)*glint*(.54+.45*warm);
	// The smallest detached pieces catch the residual gold after the
	// white front recedes. Keep a cool grey mass in the shadow.
	color += step(1.5,plume.w)*vec3(.32,.26,.15)*(.37+warm);
	ALBEDO = transported(color);
	ALPHA = coverage*plume.y*keep*smoothstep(.0,4.0,clearance.z);
}
