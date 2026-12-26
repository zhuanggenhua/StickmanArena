shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 events;

uniform float mode;
uniform vec3 hand;
uniform vec3 tip;
uniform vec3 origin;
uniform vec3 front;
uniform vec3 destination;
uniform float floor_y;
varying vec3 radiance;

float random_lane(float seed){
	vec3 a=fract(seed*vec3(.1031,.1197,.13787));
	a+=dot(a,a.yzx+31.3);
	return fract((a.x+a.y)*a.z);
}
// Splayed currents collect around the blade and flatten into the plane of the swing.
// After release the strips split into angular fins and broken shock fragments.
vec3 flow(float u,float id,vec3 seed) {
	float t=events.x;
	float dt=max(0.,events.z);
	float a=id*2.4+seed.y*.47;
	vec3 dir=vec3(cos(a),0.,sin(a));
	if(id<24.) {
		float k=pow(u,1.31);
		float circle=a+1.24*k+seed.z*3.-t*(1.82+seed.y);
		float radius=mix(195.+155.*seed.y,14.+seed.z*44.,pow(u,.63));
		float elev=(1.-u)*(109.+146.*seed.z);
		vec3 trunk=mix(vec3(0.,floor_y,0.),tip,k);
		vec3 edge=trunk+vec3(cos(circle),0.,sin(circle))*radius;
		edge.y+=elev*sin(PI*u)*1.23;
		return edge;
	}
	if(id<37.) {
		float h=clamp((u-.53)*2.,0.,1.);
		float yaw=a+seed.x*4.+u*2.-t*6.;
		vec3 side=normalize(cross(normalize(tip-hand),vec3(0.,0.,1.)));
		float radius=(12.+42.*seed.y)*sin(PI*u);
		vec3 pt=hand+(tip-hand)*(.2+2.4*u);
		return pt+(side*cos(yaw)+vec3(0.,0.,1.)*sin(yaw))*radius*(1.+h);
	}
	if(id<51.) {
		float x=fract(seed.z+max(0.,events.y)*2.7);
		float k=clamp(x*.83+u*.175,.0,1.);
		vec3 p=mix(origin,front,k);
		p+=vec3(-1.,cos(a)*1.7,sin(a)*1.2)*min(136.,.22*distance(p,origin))*(.48+.63*seed.y);
		return p;
	}
	float d=max(0.,dt-.068*seed.y);
	float speed=1.-exp(-5.2*d);
	vec3 outward=normalize(vec3(cos(a),sin(a),seed.z-.5));
	if(mode==2.)outward.x=-abs(outward.x);
	return destination+outward*(11.+speed*(125.+224.*seed.x)+u*(32.+122.*seed.z))
		-vec3(0.,114.*d*d,0.);
}
void vertex(){
	float id=floor(VERTEX.z+.5);
	float t=events.x;
	float u=UV.x;
	vec3 seed=vec3(random_lane(id+13.6),random_lane(id+24.0),random_lane(id+51.3));
	vec3 p=flow(u,id,seed);
	vec2 tangent=(mat3(MODELVIEW_MATRIX)*(flow(u+.001,id,seed)-p)).xy;
	vec2 across=normalize(vec2(-tangent.y,tangent.x)+vec2(.000001,0.));
	float w;
	float bright;
	float shape=max(.0,sin(PI*u));
	if(id<24.){
		float v=fract(seed.x+t*(.75+seed.y*.36)-u*.87);
		w=(2.+9.*seed.x)*v*shape;
		bright=smoothstep(.32,.66,t)*(1.-smoothstep(1.04,1.24,t))*v*.72;
	} else if(id<37.){
		float edge=1.-abs(2.*fract(u*3.41-t*2.+seed.z)-1.);
		w=(1.4+3.8*seed.y)*shape*(.37+edge);
		bright=smoothstep(.51,.89,t)*(1.-smoothstep(1.17,1.29,t))*.74;
	} else if(id<51.){
		w=(1.1+6.7*seed.y)*pow(1.-u,.84);
		bright=smoothstep(.025,.16,events.y)*(1.-smoothstep(.12,.39,events.z))*.9;
	} else {
		float age=events.z-.068*seed.y;
		w=(1.+14.*seed.z)*max(0.,min(u*5.,(1.-u)*1.21));
		bright=mode<.5?.0:smoothstep(.0,.04,age)*(1.-smoothstep(.07,.29,age))*1.04;
	}
	radiance=mix(vec3(1.,.55,.025),vec3(1.03,.93,.57),seed.z)*bright;
	vec4 pt=MODELVIEW_MATRIX*vec4(p,1.);
	pt.xy+=across*w*UV.y*length(MODELVIEW_MATRIX[0].xyz);
	POSITION=PROJECTION_MATRIX*pt;
}
void fragment(){
	float e=abs(UV.y);
	ALBEDO=transported(radiance*(1.-smoothstep(.32,1.,e)));
	ALPHA=1.;
}
