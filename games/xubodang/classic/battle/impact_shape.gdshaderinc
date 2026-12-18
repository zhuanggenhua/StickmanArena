// Analytic ink strokes, in units of half a billboard. Keep the center at
// the contact point, then let the fragments travel independently.
uniform float age = 0.0;
uniform int style = 1;
float shard(vec2 p, vec2 axis, float reach, float breadth, float hole){
	float u=dot(axis,p);
	float v=abs(dot(vec2(-axis.y,axis.x),p));
	return min(min(u-hole,reach-u),breadth*(1.0-u/reach)-v);
}
vec4 mark(vec2 uv){
	vec2 p=vec2(uv.x-.5,.5-uv.y)*2.;
	float t=age;
	float hole=smoothstep(.29,.93,t)*.57-.06;
	float k=1.-.78*t;
	float len=.68+.23*sin(t*3.14);
	vec3 tint=vec3(1.,.38,.065);
	float d=.127*k-length(p)-max(hole,0.);
	if(style==2){
		// Cutting blow: one long diagonal split and two small chips.
		d=max(d,shard(p,vec2(.6,.8),len,.074*k,hole));
		d=max(d,shard(p,vec2(-.6,-.8),len*.92,.068*k,hole));
		d=max(d,shard(p,vec2(.92,.392),len*.55,.079*k,hole));
		d=max(d,shard(p,vec2(-.24,-.971),len*.46,.067*k,hole));
		tint=vec3(.27,.77,1.);
	}else if(style==4){
		// Rising embers leave the center open as the column ignites.
		p.y-=t*.24;
		d=max(d,shard(p,vec2(.18,.984),len,.194*k,hole));
		d=max(d,shard(p,vec2(-.52,.854),len*.75,.151*k,hole));
		d=max(d,shard(p,vec2(.71,.704),len*.66,.135*k,hole));
		d=max(d,shard(p,vec2(-.91,.415),len*.46,.1*k,hole));
		d=max(d,shard(p,vec2(.85,-.527),len*.36,.09*k,hole));
		tint=vec3(1.,.22,.04);
	}else if(style==3){
		float r=length(p);
		float rad=.19+t*.72;
		d=max(d,.045*k-abs(r-rad));
		d=max(d,min(.11*k-abs(p.y),len-abs(p.x)*1.1-abs(p.y)*7.));
		d=max(d,.083*k-abs(p.x)-abs(p.y)*.16);
		tint=vec3(.21,.78,1.);
	}else{
		// Outward chips of different lengths. No symmetric cross or bloom.
		float width=style==0?.205:.118;
		d=max(d,shard(p,vec2(.6,.8),len,width*k,hole));
		d=max(d,shard(p,vec2(.94,.341),len*.76,width*k,hole));
		d=max(d,shard(p,vec2(-.19,.982),len*.60,width*k,hole));
		d=max(d,shard(p,vec2(-.8,.6),len*.47,.068*k,hole));
		d=max(d,shard(p,vec2(.8,-.6),len*.44,.085*k,hole));
		d=max(d,shard(p,vec2(-.5,-.866),len*.33,.055*k,hole));
	}
	float aa=max(.001,fwidth(p.y)*.55);
	return vec4(mix(tint,vec3(1.),smoothstep(.009,.061,d)*(1.-smoothstep(.4,.9,t))),
		smoothstep(-aa,aa,d)*(1.-smoothstep(.7,1.,t)));
}