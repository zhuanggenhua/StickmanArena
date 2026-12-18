shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float phase;
uniform float brightness;
float plume(vec2 p,vec2 mid,vec2 width,float slope){
	vec2 t=p-mid;
	t.y+=slope*t.x;
	t/=width;
	return exp(-dot(t,t));
}
void fragment(){
	vec2 p=UV;
	p.y*=1.0+phase*.20;
	p.x+=phase*.08*p.y;
	float haze=plume(p,vec2(.57,.19),vec2(.38,.19),.08);
	float lip=plume(p,vec2(.68,.27),vec2(.16,.12),.46);
	float crest=plume(p,vec2(.67,.5),vec2(.22,.14),1.02);
	float fin=plume(p,vec2(.45,.36),vec2(.23,.075),.45);
	float skid=plume(p,vec2(.54,.085),vec2(.40,.045),.018);
	float edge=smoothstep(.0,.15,p.x)*(1.0-smoothstep(.85,1.,p.x));
	float tail=plume(p,vec2(.26,.19),vec2(.25,.034),-.14);
	float energy=.31*haze+.48*lip+.43*crest+.28*fin+.38*skid+.18*tail;
	ALBEDO=vec3(.94,.98,1.);
	ALPHA=energy*edge*brightness*.44;
}
