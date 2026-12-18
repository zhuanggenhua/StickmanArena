shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float strength = 1.0;

// Coordinates in the weapon plane. x=0 is the metal tip, x=1 the tail.
void fragment(){
	vec2 p = vec2(1.0-UV.x, (UV.y-0.5)*2.1);
	float x=p.x;
	float y=abs(p.y);
	float aa=max(fwidth(p.y)*0.6,0.001);
	float head=2.28*x+0.10*p.y;
	float body=min(head,0.64-0.31*x);
	float fringe=min(0.66-x*0.46,(0.57+0.14*p.y-x)*4.3);
	float edge=max(body,min(head,fringe));
	float plume=min(2.72*x-y, y-0.17-3.9*max(0.,x-.151+.002*p.y));
	float split=0.556+0.14*p.y+0.10*cos(p.y*21.0)+0.08*sin(p.y*38.0);
	float mass=max(min(plume,(.43-x)*8.),min(edge-y,(split-x)*4.0));
	float line=max(0.091-abs(p.y+0.12),0.048-abs(p.y-0.245));
	line=max(line,0.027-abs(p.y+0.39));
	line=min(line,(0.96-x)*0.23);
	float thin=min(line,head-y);
	float a=smoothstep(-aa,aa,mass)*mix(1.0,0.48,smoothstep(0.52,0.69,x));
	float b=smoothstep(-aa,aa,thin)*(1.0-smoothstep(0.36,1.0,x));
	ALBEDO=mix(vec3(1.,.79,.53),vec3(1.,.975,.89),smoothstep(-.015,.055,mass));
	ALPHA=max(a,b)*strength;
}
