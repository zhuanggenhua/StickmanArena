// The court and the masonry use the same world-space colony pattern.
float moss_hash(vec2 q) {
	vec3 h = fract(q.xyx * vec3(.1031,.103,.0973));
	h += dot(h,h.yzx + 33.33);
	return fract((h.x+h.y)*h.z);
}

float moss_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(moss_hash(i),moss_hash(i+vec2(1.,0.)),f.x),
	           mix(moss_hash(i+vec2(0.,1.)),moss_hash(i+1.),f.x),f.y);
}

vec3 weathered(vec3 stone, vec3 point, float damp) {
	vec2 uv = point.xz + point.y*vec2(.73,1.27);
	float tuft = moss_noise(uv*9.4);
	float grain = moss_noise(uv*31.);
	float bed = .49*moss_noise(uv*1.27)+.28*moss_noise(uv*3.8)+.16*tuft+.07*grain;
	float coverage = bed+.39*damp;
	vec3 moss = mix(vec3(.33,.413,.296),vec3(.655,.68,.404),.63*tuft+.37*grain);
	stone *= 1.-.075*smoothstep(.731,.86,coverage);
	return mix(stone,moss,.80*smoothstep(.817,.916,coverage));
}
