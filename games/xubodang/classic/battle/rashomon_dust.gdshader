shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float age;
uniform float index;
float hash(vec2 p){
	return fract(sin(dot(p,vec2(87.31,37.12)))*4391.42);
}
float noise(vec2 p){
	vec2 f=fract(p),i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void fragment(){
	if(age<0. || age>1.16)discard;
	vec2 q=UV*2.-1.;
	if(index>2.5){
		float r=length(q);
		float a=atan(q.y,q.x)*1.91;
		float fork=abs(fract(a+noise(q*8.)*.46+.12*noise(q*28.))-.5);
		float line=1.-smoothstep(.008,.028,fork*max(.08,r));
		ALPHA=line*(1.-smoothstep(.57,.87,r))*(1.-smoothstep(age*6.,age*6.+.05,r))*(1.-smoothstep(.3,.68,age));
		ALBEDO=vec3(.11,.073,.06);
	}else{
		float y=.79-q.y;
		vec2 p=vec2(q.x*7.,y*2.85)+vec2(index*15.,age*3.);
		float n=noise(p)*.61+noise(p*2.3)*.28+noise(p*5.7)*.11;
		float width=.55+.4*smoothstep(0.,.6,age);
		float mass=(.52+n*.9)*smoothstep(0.,.23,age)*(1.-smoothstep(.27,1.16,age));
		float edge=mass-y-abs(q.x/width)*.52;
		float alpha=smoothstep(-.08,.15,edge)*smoothstep(-.19,.08,y)*(1.-smoothstep(.79,1.,abs(q.x)));
		ALPHA=alpha*(1.-smoothstep(.49,1.13,age))*.75;
		ALBEDO=mix(vec3(.32,.23,.21),vec3(.96,.78,.57),clamp(.36+.53*y+.35*n,0.,1.));
	}
}
