shader_type sky;

// Stacked, wind-swept cumulus silhouettes in direction space.
float bank(vec2 p) {
	p.x -= p.y*1.12;
	p.y += 0.014*sin(28.0*p.x)+0.006*sin(65.0*p.x);
	p.x += 0.01*sin(p.y*102.0);
	float a = length((p-vec2(0.0,0.0))/vec2(0.31,0.022));
	float b = length((p-vec2(0.065,0.038))/vec2(0.105,0.081));
	float c = length((p-vec2(-0.065,0.02))/vec2(0.087,0.058));
	float d = length((p-vec2(0.19,0.014))/vec2(0.086,0.06));
	return min(min(a,b),min(c,d));
}
void sky() {
	vec2 p = vec2(atan(EYEDIR.x, -EYEDIR.z),EYEDIR.y);
	vec3 base = mix(vec3(.45,.84,1.),vec3(.17,.35,.94), smoothstep(.0,.56,p.y));
	float cloud = min(bank((p-vec2(-.43,.32))*1.48),bank((p-vec2(.57,.326))*1.58));
	float sun = min(bank((p-vec2(-.42,.336))*1.48),bank((p-vec2(.58,.344))*1.58));
	cloud = min(cloud,bank((p-vec2(.231,.403))*3.2));
	sun = min(sun,bank((p-vec2(.235,.413))*3.2));
	vec3 color = mix(vec3(.76,.79,1.),vec3(1.),1.-smoothstep(.97,1.,sun));
	color = mix(color,vec3(.18,.20,.44),smoothstep(.94,1.,cloud));
	COLOR = mix(base,color,1.-smoothstep(.99,1.025,cloud));
}
