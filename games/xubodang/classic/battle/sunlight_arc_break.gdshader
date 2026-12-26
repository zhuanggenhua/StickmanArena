shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 events;

// Two expanding pressure fronts. The opening in the middle leaves the
// fighter and the new cutting edge visible between the shattered rims.
uniform vec3 destination;
uniform vec3 origin;
uniform float mode;
uniform bool launch;
varying vec2 local;
varying float age;
void vertex() {
	age=launch ? events.y : events.z;
	vec3 pt=launch ? origin : destination;
	float forward=sign(MODELVIEW_MATRIX[2].z);
	local=(UV*2.-1.)*373.;
	VERTEX=pt+vec3(local.x,-local.y,forward*4.);
}
float rnd(float id){return fract(sin(id*48.917)*3118.713);}
void fragment(){
	float t=age;
	if(t<.0||t>.56||(!launch&&mode<.5)) discard;
	vec2 p=local;
	p.y*=launch?.84:.96;
	float r=length(p);
	float phi=atan(p.y,p.x+.0001);
	float k=clamp(t/(launch?.178:.36),0.,1.);
	float sweep=1.-pow(1.-k,launch ? 2.65 : 4.63);
	float size=launch?198.:mode>1.5?144.:288.;
	float cell=phi*12.1+sin(phi*19.)*.65;
	float grit=rnd(floor(cell));
	float large=sin(phi*5.+.67)+.67*cos(11.*phi-.7)+.5*sin(17.*phi);
	float ridge=sin(phi*39.+.1)*sin(phi*53.);
	float edge=(.89+.052*large+.022*ridge)*size*sweep;
	float notch=abs(fract(cell+.008*(r-edge))-.5)*2.;
	float inner=edge-(13.+size*.137*(1.-k))*(.61+.24*large+.94*notch*grit);
	float q=r-edge;
	float rim=smoothstep(inner-1.,inner+2.,r)*(1.-smoothstep(-1.,1.,q));
	float halo=exp(-abs(q)*.08);
	float peak=1.-smoothstep(1.,3.,abs(q+3.5));
	float outburst=phi*5.39+.23;
	float width=rnd(floor(outburst)+.4);
	float a=abs(fract(outburst)-.5);
	float ray=(1.-smoothstep(.029,.055,a))*(1.-smoothstep(.65,1.23,r/max(1.,edge)))*width;
	float shear=smoothstep(.4,.69,grit)*(1.-smoothstep(.19,.29,notch+.47*max(0.,q)/size));
	shear*=smoothstep(.0,12.,q)*(1.-smoothstep(size*.21,size*.42,q));
	float first=1.-smoothstep(.009,.046,t);
	float hot=first*(1.-smoothstep(.1,1.,r/(94.+93.*k)));
	float opacity=1.-smoothstep(.3,1.,k);
	float brush=smoothstep(-.83,.19,large+grit+.4*ridge-.4*k);
	vec3 color=mix(vec3(1.0,.59,.035),vec3(1.23,1.15,.98),clamp(rim+.79*peak+ray+hot,0.,1.));
	float alpha=clamp((rim+peak*.64)*brush+halo*.23+shear*.67+ray*.49+hot,0.,1.)*opacity;
	alpha*=1.-smoothstep(.64,.99,abs(local.y)/max(18.,edge))*.24;
	ALBEDO=transported(color);
	ALPHA=alpha;
}
