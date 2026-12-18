shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool body = false;
void fragment(){
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(vec3(-.5,.85,.5)));
	vec3 base = COLOR.rgb;
	vec3 ink = vec3(.025,.019,.06);
	vec3 fill = base * (lit > .1 ? vec3(1.) : vec3(.76,.72,.84));
	ALBEDO = mix(ink, fill, smoothstep(.18,.32,abs(dot(n,VIEW))));
	if (body) {
		if (dot(n, VIEW) < 0.) { lit = -lit; }
		ALBEDO = mix(vec3(.038,.036,.056),vec3(.16,.157,.197),smoothstep(-.75,.88,lit)) + vec3(.07)*pow(max(lit,0.),12.);
	}
}
