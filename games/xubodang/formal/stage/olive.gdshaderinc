// Surface-anchored cutouts let the branches, masonry and sky show through
// the thin areas. The same test applies to the light's shadow pass.
bool olive_gap(vec3 p, float exposure) {
	vec2 a = vec2(p.x+.42*p.z, p.y-.67*p.z);
	vec2 b = vec2(p.z-.55*p.x, p.y+.45*p.x);
	float gap = .30*moss_noise(a*4.7)+.36*moss_noise(b*9.)+.34*moss_noise(a*17.);
	return gap < .39+.20*clamp((exposure-.08)/.72,0.,1.);
}

// One value gradient spans the crown. Both sides of each short leaf
// inherit the same light as the surrounding surface.
vec3 olive_color(vec3 p, vec3 tint, bool is_leaf, float key) {
	if (!is_leaf) {
		float groove = moss_noise(vec2((p.x+.71*p.z)*14.,p.y*2.4));
		float t = .42*key + .31*groove + 1.9*(tint.r-.11);
		return mix(vec3(.391,.351,.327),vec3(.715,.602,.49),clamp(t,0.,1.));
	}
	vec2 uv = p.xy + p.z*vec2(.86,-.51);
	float light = (tint.g-.128)/.28;
	float paint = .15*(moss_noise(uv*4.4)-.5) + .135*(moss_noise(p.yz*18.+p.x*vec2(13.,10.))-.5);
	float t = clamp(light+paint+.145*tint.r,0.,1.);
	vec3 c = mix(vec3(.303,.375,.38),vec3(.465,.557,.495),smoothstep(.04,.64,t));
	return mix(c,vec3(.694,.75,.591),smoothstep(.53,1.04,t));
}
