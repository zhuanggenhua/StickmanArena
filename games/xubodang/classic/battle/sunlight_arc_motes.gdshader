shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"

uniform vec4 events;
uniform float mode;
uniform vec3 hand;
uniform vec3 tip;
uniform vec3 origin;
uniform vec3 destination;
uniform vec3 front;
uniform float floor_y;
varying vec3 tint;
varying float shape;

float rand01(float n) {
	vec3 k = fract(n*vec3(.1031,.11369,.13787));
	k += dot(k,k.yzx+19.19);
	return fract((k.x+k.y)*k.z);
}
float life(float age) {
	return smoothstep(0.0,.08,age)*(1.0-smoothstep(.46,1.0,age));
}
vec3 orbit(float a) { return vec3(cos(a),0.0,sin(a)); }

void vertex() {
	float id = floor(VERTEX.z+.5);
	float r = rand01(id+31.1);
	float s = rand01(id+511.0);
	float j = rand01(id+73.8);
	float m = rand01(id+337.1);
	float t = events.x;
	float a = events.y;
	float age = events.z;
	float amp = smoothstep(14.0/60.0,1.19,t)*(1.0-smoothstep(.012,.25,a));
	float floor_charge = smoothstep(.18,.77,t)*(1.0-smoothstep(.0,.49,a));
	vec3 p = vec3(0.0);
	vec3 velocity = vec3(0.0,1.0,0.0);
	vec2 radius = vec2(1.0);
	vec3 color = mix(vec3(1.0,.51,.035),vec3(1.0,.92,.38),s*s);
	float brightness = 0.0;
	shape = 0.0;
	if (id < 120.0) {
		// Uneven rising seed beds. Near sparks drift into and out of the
		// figure plane. Some are fast streaks, others soft defocused motes.
		float u = fract(r + t*(.58+.93*j));
		float phase = s*6.283185 + u*(1.0+2.1*m);
		float shell = (62.0+412.0*m)*pow(1.-u,.72);
		p = orbit(phase)*shell + orbit(s*9.0+u*9.0)*9.0;
		p.y = floor_y+26.0+(226.0+j*211.0)*u;
		p.x+=u*tip.x;
		velocity = vec3(-sin(phase)*.65,1.0,cos(phase)*.65);
		radius = j > .72 ? vec2(1.9,7.3+9.0*s) : vec2(4.+10.8*m*m);
		brightness = life(u)*floor_charge*(.4+.53*sin(39.0*t+j*31.0)+.63*m);
		brightness = max(.0,brightness)*2.16;
		if (s > .91) {
			shape = 1.0;
			radius = vec2(12.0+7.0*j);
			brightness *= 1.67;
		}
	} else if (id < 154.0) {
		// Accelerating helix feeding the point of the raised sword.
		float u = fract(m+t*(.95+.6*s));
		float phase = j*6.283185+u*4.95;
		vec3 rim = orbit(phase)*(106.0+65.0*r);
		p = mix(vec3(0.0,floor_y,0.0),tip,u)+rim*(1.0-u*u);
		velocity = tip + orbit(phase+1.5708)*240.0*(1.0-u)-rim*2.0*u;
		radius = vec2(2.05,10.0+17.0*u);
		brightness = amp*life(u)*1.39*(1.0-smoothstep(-.107,-.01,a));
	} else if (id < 222.0) {
		// Detached streaks slide along the moving lip and break away.
		float u = fract(r + max(0.0,a)*(1.67+j));
		float phase = m*6.283185+1.43*u;
		vec3 axis = normalize(destination-origin);
		vec3 normal = normalize(cross(axis,vec3(0.0,1.0,0.0)));
		vec3 spoke = normal*cos(phase)+cross(normal,axis)*sin(phase);
		float seek = mix(smoothstep(.34,.68,age),1.0,u);
		float eject = 1.0-exp(-max(0.0,age)*5.0);
		float cone = min(1.52,distance(front,origin)*seek/max(1.0,distance(destination,origin)));
		p = mix(origin,front,seek)+spoke*(9.0+(85.0+77.0*s+eject*31.0)*cone);
		velocity = axis+spoke*(.19+.24*s);
		radius = vec2(1.5+2.2*m,15.0+47.0*j);
		brightness = smoothstep(.01,.12,a)*life(u)*.65*(1.0-smoothstep(.36,.64,age));
	} else if (id < 310.0) {
		// Damage scatters forward and up. A blocked wave fans back from
		// the shield. Nothing is emitted in the target lane on a miss.
		float travel = max(0.0,age-j*.089);
		float u = travel/(.44+.91*m);
		float speed = 1.0-exp(-3.15*travel);
		vec3 dir = orbit(s*6.283185);
		dir.x = mode == 2.0 ? -abs(dir.x)*.67 : dir.x+.46;
		dir.y = r*1.64-.33;
		dir = normalize(dir);
		float range = (102.0+181.0*j)*(mode == 2.0 ? .73 : 1.0);
		p = destination + dir*range*speed;
		p.y -= 189.0*travel*travel;
		velocity = dir*range*(3.15-3.15*speed)-vec3(0.0,378.0*travel,0.0);
		radius = vec2(1.7+3.8*s,4.6+(1.0-speed)*(12.0+68.0*m));
		brightness = mode > 0.0 ? (1.2+1.08*s)*life(u) : 0.0;
		if (j < .19) {
			radius = vec2(14.0);
			shape = 1.0;
		}
	} else if (id < 366.0) {
		// Broad brush-like spray travels sideways at floor level.
		float passage = mix(0.0,a-age,r);
		float u = (a-passage-j*.056)/(.31+m*.56);
		float e = clamp(u,0.0,1.0);
		float side = s < .5 ? -1.0 : 1.0;
		p = mix(origin,destination,r);
		p.y = floor_y+5.0+(29.0+51.0*r)*sin(e*3.141593);
		p.x += e*(60.0+m*97.0);
		p.z += side*(31.0+(172.0+80.0*j)*e);
		velocity = vec3(106.0,cos(e*3.141593)*115.0,side*224.0);
		radius = vec2(3.0+7.0*j,9.0+m*45.0);
		brightness = life(u)*(.33+.52*s);
	} else if (id < 392.0) {
		// Incandescence along the actual blade. Leave its guard and both
		// hands free. This layer continues for a beat after the wave leaves.
		float u = (id-366.0)/25.0;
		p = mix(hand,tip,.16+.84*u);
		p.z += sign(MODELVIEW_MATRIX[2].z)*3.0;
		velocity = tip-hand;
		radius = vec2(7.3+8.2*u,12.0);
		brightness = amp*(.12+.16*u)*(.93+.17*sin(31.0*t-u*13.0));
		color = vec3(1.0,.61,.113);
	} else if (id < 394.0) {
		p = tip;
		float pulse = .91+.09*sin(31.0*t);
		shape = id < 393.0 ? 1.0 : 2.0;
		radius = id < 393.0 ? vec2(56.0,90.0)*pulse : vec2(101.0)*pulse;
		brightness = amp*(id < 393.0 ? 2.07 : .51)*(1.0-smoothstep(.0,.089,a));
	} else if (id < 395.0) {
		// The anticipation glint remains on the moving blade until release.
		p = a < 0.0 ? tip : origin;
		shape = 1.0;
		radius = vec2(129.0,158.0)*(1.0+max(a,0.0)*1.3);
		brightness = smoothstep(-.02,.014,a)*(1.0-smoothstep(.025,.17,a))*1.43;
		brightness += smoothstep(.025,.15,a)*(1.0-smoothstep(.29,.45,age))*.41;
	} else if (id < 396.0) {
		p = destination;
		shape = 2.0;
		radius = vec2(mode == 2.0 ? 157.0 : 212.0)*(.61+smoothstep(.0,.71,age));
		brightness = mode > 0.0 ? step(0.0,age)*(1.0-smoothstep(.021,.36,age))*.92 : .0;
	} else {
		// Ground chips tear off at the passing wave front. One contact,
		// then a shorter skip at the same horizontal speed.
		float onset = .11+(mode == 1.0 ? 1.47 : .89)*sqrt(j);
		float dt = a-onset*(a-age)-.036*m;
		float cycle = .144+.19*s;
		float u = dt/cycle;
		float lift = 13.0+61.0*m*m;
		vec3 v = vec3(.72+s*1.18,0.0,sign(r-.5)*(.41+1.36*m));
		if (mode == 2.0 && onset > .71) v.x = -abs(v.x);
		p = mix(origin,destination,onset)+v*max(.0,dt)*206.0;
		float jump = clamp(u,0.0,1.0);
		float skip = clamp((u-1.0)*1.8,0.0,1.0);
		p.y = floor_y+3.0+lift*(4.0*jump*(1.0-jump)+1.22*skip*(1.0-skip));
		velocity = v*206.0;
		velocity.y = lift/cycle*(u < 1.0 ? 4.0-8.0*jump : 2.2-4.4*skip);
		radius = vec2(1.3+2.4*s,3.4+17.0*j*(1.0-jump));
		brightness = life(u/1.57)*(.92+.99*r);
		color = mix(vec3(1.0,.56,.056),vec3(1.0,.96,.64),m);
	}
	tint = color*max(0.0,brightness);
	vec4 center = MODELVIEW_MATRIX*vec4(p,1.0);
	vec2 dir = normalize((mat3(MODELVIEW_MATRIX)*velocity).xy+vec2(.000001,0.0));
	vec2 axes = radius*UV;
	center.xy += (vec2(dir.y,-dir.x)*axes.x+dir*axes.y)*length(MODELVIEW_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX*center;
}

void fragment() {
	float d2 = dot(UV,UV);
	if (d2 >= 1.0 || tint.r < .002) discard;
	float energy = exp(-d2*5.7);
	if (shape > 1.5) {
		energy = .54*exp(-d2*5.3)+1.02*exp(-d2*43.0);
	} else if (shape > .5) {
		float cross_light = exp(-abs(UV.x)*65.0)+exp(-abs(UV.y)*45.0);
		energy = (cross_light*.82+exp(-d2*51.0))*exp(-d2*3.2);
	}
	vec3 c = tint*energy;
	c.b += .38*smoothstep(.79,1.61,c.g);
	ALBEDO = transported(c);
	ALPHA = 1.0;
}
