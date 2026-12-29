shader_type canvas_item;
void fragment(){
	vec2 q = fract(FRAGCOORD.xy*vec2(.105,.127));
	float grain = fract(37.71*fract(dot(q,vec2(23.3,53.9))));
	vec3 c = mix(vec3(.965,.95,.889),vec3(.84,.87,.819),UV.y);
	c += .019*(grain-.5)-.08*pow(length(UV-.5),2.);
	COLOR = vec4(c,1.);
}
