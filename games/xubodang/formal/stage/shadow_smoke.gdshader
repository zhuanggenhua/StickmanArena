shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float age;
uniform float side;
varying vec2 local;

void vertex(){
	vec4 c = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
	POSITION = PROJECTION_MATRIX * (c + vec4(VERTEX.xy,0.,0.));
	local = vec2(VERTEX.x*side,VERTEX.y+.94);
}

// Each billow has one continuous silhouette and a curling shaded underside.
// Distort the contours in local space so the lobes travel with the cloud.
float billow(vec2 p, float r){
	float d=length(p)-r;
	d=min(d,length(p+vec2(.64,.18)*r)-.53*r);
	d=min(d,length(p-vec2(.54,.08)*r)-.63*r);
	return min(d,length(p-vec2(-.35,.61)*r)-.59*r);
}

void fragment(){
	float t=age;
	vec2 p=local;
	float bloom=smoothstep(0.,.095,t);
	float rise=smoothstep(.08,.53,t);
	float swell=smoothstep(0.,.25,t);
	vec2 core=vec2(.07*rise,.20+.49*bloom+.50*rise);
	vec2 delta=p-core;
	float a=atan(delta.y,delta.x+.0001);
	float rays=pow(max(0.,cos(a*7.+sin(a*4.)*2.)),23.);
	float radius=length(delta*vec2(1.,.86));
	float flash=(1.-smoothstep(.06,.16,t))*(1.-smoothstep(.22,.26,radius-bloom*(.43+.71*rays)));
	float arc=abs(radius-(.28+.99*smoothstep(0.,.22,t)));
	float ring=(1.-smoothstep(.009,.026,arc))*(1.-smoothstep(.10,.22,t))*smoothstep(-.1,.6,sin(3.*a+21.*t));
	float white=max(flash,ring)*smoothstep(-1.08,-.89,delta.x);
	vec2 curl=.023*sin(delta.yx*14.+t*16.)+.012*cos(delta*23.-t*10.);
	vec2 cloud=delta+curl;
	float body=billow(cloud*vec2(1.,.83),.62*bloom*(1.-smoothstep(.09,.28,t)));
	float light=1.;
	for(int i=0;i<5;i++){
		float j=float(i);
		float n=fract(j*.38197+.13);
		float theta=j*1.256637+.13*side+.86*rise;
		vec2 v=vec2(cos(theta),sin(theta));
		vec2 offset=v*(vec2(.27,.43)*bloom+.14*swell+.14*rise);
		float size=(.325+.115*n)*bloom*(1.-smoothstep(.11+.062*n,.35+.20*n,t));
		vec2 q=cloud-offset;
		float d=billow(q,size);
		body=min(body,d);
		vec2 cap=q+vec2(.19,-.29)*size;
		float lit=billow(cap+vec2(-v.y,v.x)*.2*size,.94*size);
		light=min(light,max(lit,d));
		// Small fragments separate from the outside before the centre opens.
		vec2 fleck=q-v*(.64+.18*rise);
		if(v.x<-.76){continue;}
		float dot_d=billow(fleck,.095*smoothstep(-.83,-.41,v.x)*smoothstep(.08,.17,t)*(1.-smoothstep(.2,.39+.15*n,t)));
		body=min(body,dot_d);
		light=min(light,dot_d+.03);
	}
	for(int i=-1;i<=1;i+=2){
		vec2 foot=vec2(float(i)*(.18+.64*swell+.23*rise),.10+.21*rise);
		float d=billow((p-foot+curl)*vec2(.64,1.33),.24*bloom*(1.-smoothstep(.08,.28,t)));
		body=min(body,d);
		light=min(light,d+.047);
	}
	float opacity=(1.-smoothstep(-.016,0.,body))*smoothstep(0.,.025,t);
	float shade=smoothstep(-.016,.004,light);
	vec3 ink=mix(vec3(1.,.992,.977),vec3(.70,.73,.77),shade);
	ALBEDO=mix(ink,vec3(1.),max(white*(1.-opacity),1.-smoothstep(.064,.113,t)));
	ALPHA=max(white,opacity)*smoothstep(-.04,.06,p.y)*(1.-smoothstep(.49,.56,t));
}
