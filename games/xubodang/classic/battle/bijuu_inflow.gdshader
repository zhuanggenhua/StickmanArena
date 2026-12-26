shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform vec3 socket;
uniform float radius;
uniform float clock;
varying float opacity;
varying float blue;
varying vec2 offset;
float hash(float v){return fract(sin(v*48.321)*351.83);}
void vertex(){
	float id=VERTEX.x;
	float cycle=(clock-.45)*(.87+.45*hash(id+89.))+hash(id+21.);
	float age=fract(cycle);
	float seed=id+floor(cycle)*41.;
	float side=hash(seed+15.);
	float angle=3.14+(side-.5)*2.56;
	float w=hash(seed+4.);
	// Project the inward trajectory across the front hemisphere. Never
	// render the swallowed end of a path or a streak behind a droplet.
	vec2 start=vec2(cos(angle),sin(angle))*vec2(min(89.,radius+22.+14.*w),radius*.64+22.+18.*w);
	vec2 target=vec2(hash(seed+81.)*.65-.18,hash(seed+67.)-.5)*radius;
	vec2 pos=mix(start,target,age*(.64+.36*age))+vec2(-start.y,start.x)*.12*sin(age*3.14159);
	float absorb=smoothstep(.79,1.,age);
	float size=(1.82+1.5*w)*(1.-.82*absorb);
	offset=UV;
	VERTEX=socket+vec3(pos+UV*size,-radius-5.);
	opacity=smoothstep(.38,.55,clock)*(1.-smoothstep(1.78,2.11,clock))
		*smoothstep(.01,.19,age)*(1.-absorb);
	blue=step(.32,hash(seed+70.));
}
void fragment(){
	float d=length(offset);
	float alpha=opacity*(1.-smoothstep(.74,1.,d));
	if(alpha<.006)discard;
	vec3 dye=mix(vec3(.49,.075,.072),vec3(.235,.40,.67),blue);
	vec3 pigment=mix(dye,vec3(.036,.02,.065),smoothstep(.37,.92,d));
	pigment+=.15*(1.-smoothstep(.0,.53,length(offset+.21)));
	ALBEDO=transported(pigment*alpha);
	ALPHA=alpha;
}
