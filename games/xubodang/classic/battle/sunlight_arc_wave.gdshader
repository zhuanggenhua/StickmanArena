shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_back, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 events;

// Truncated cone in a world-space box. Evaluate the bright facets at the
// closest point of the eye ray to the axis, clipped to the moving front.
uniform vec3 size;
uniform float mode;
uniform vec2 flight;
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 entry;
varying vec3 eye;
void vertex(){
	entry=VERTEX;
	eye=inverse(MODELVIEW_MATRIX)[3].xyz;
}
float line(float x, float w){return 1.-smoothstep(w,w+.016,abs(x));}
void fragment(){
	vec3 ray=normalize(entry-eye);
	vec3 span=(size*.5-sign(ray)*entry)/max(abs(ray),vec3(.00001));
	float path=min(span.x,min(span.y,span.z));
	float at=events.z;
	float dt=events.y;
	float travel=flight.x;
	float reach=max(1.,flight.y);
	float clear=smoothstep(.34,.66,at);
	float tail=clear*travel;
	float near_t=0.;
	if (abs(ray.x)>.0001) {
		vec2 limits=(vec2(tail,travel)-entry.x-size.x*.5)/ray.x;
		near_t=max(0.,min(limits.x,limits.y));
		path=min(path,max(limits.x,limits.y));
	}
	float mid=clamp(-dot(entry.yz,ray.yz)/max(.00001,dot(ray.yz,ray.yz)),near_t,max(near_t,path));
	if(path<=near_t)discard;
	vec3 p=entry+mid*ray;
	float x=p.x+size.x*.5;
	float u=clamp(x/reach,0.,1.7);
	float f=clamp((x-tail)/max(1.,travel-tail),0.,1.);
	float cut=travel-x;
	float hit=mode==1.?smoothstep(0.,.055,at):0.;
	float breathe=1.-.56*smoothstep(.23,.59,at);
	float width=(13.+min(122.,u*102.))*(.77+.23*smoothstep(.0,.09,dt))*breathe;
	float k=length(p.yz)/max(1.,width);
	float v=(p.y*sign(ray.z+.00001)*-1.+p.z*.15)/max(1.,width);
	float run=fract(x*.0028-dt*4.3);
	float barb=abs(fract(v*3.97+run*.84)-.5);
	float flank=step(.12,abs(v))*(21.+64.*barb);
	float arrow=1.-smoothstep(cut-1.,cut+1.,k*(34.+flank)+7.*barb);
	float taper=1.-smoothstep(.18,.92,f);
	float back=smoothstep(tail,tail+9.+45.*clear,x);
	float chip=abs(fract(x*.008+v*1.63-dt*11.)-.5);
	float bite=step(.76,k)*smoothstep(.25,.48,chip);
	float rim=1.-smoothstep(.98,1.016,k+bite*.17);
	float inner=1.-smoothstep(.73,.77,k);
	float main_ray=line(v+.17,.196+.042*taper);
	float second=line(v-.57,.142);
	float border=line(k-.899,.021)+line(v+.677,.036);
	float thin=line(v-.31-.12*run,.012)*smoothstep(.23,.68,run);
	float tear=line(k-(1.16+.33*run),.042)*smoothstep(.0,.33,run)*(1.-smoothstep(.55,1.,run));
	float penumbra=exp(-abs(k-.9)*5.);
	vec3 ink=mix(vec3(.88,.32,.002),vec3(1.0,.64,.006),inner);
	ink=mix(ink,vec3(1.09,1.06,.965),clamp(main_ray+second+border+thin+tear,0.,1.));
	ink+=vec3(.08,.05,.0)*smoothstep(.4,.52,chip)*inner;
	float nd=texture(scene_depth,SCREEN_UV).r;
	float visibility=1.;
	if(nd>0.){
		float z=CLIP_SPACE_FAR<0.?nd*2.-1.:nd;
		vec4 world_stop=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		float length_to_surface=length(world_stop.xyz/world_stop.w)/length(MODEL_MATRIX[0].xyz);
		float gap=length_to_surface-distance(entry,eye)-mid;
		visibility=mix(.12,1.,smoothstep(2.,17.,gap));
	}
	// Fleeting dark breaks along the taper keep the gold and white planes separate.
	float cleft=smoothstep(.02,.065,.085*run-abs(v-.237+.054*run))*smoothstep(.22,.7,f);
	ink*=1.-.62*cleft;
	float snap=1.-.52*smoothstep(.06,.095,at)*(1.-smoothstep(.115,.16,at))*hit;
	float envelope=back*(1.-smoothstep(.42,.66,at))*smoothstep(.0,.012,dt)*snap;
	if(mode==2.)envelope*=1.-smoothstep(.05,.27,at);
	ALBEDO=transported(ink);
	ALPHA=clamp(arrow*rim+tear*arrow+penumbra*.22*arrow,0.,1.)*visibility*envelope;
}
