shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float l = dot(c, vec3(.299,.587,.114));
	float chroma = max(max(c.r,c.g),c.b)-min(min(c.r,c.g),c.b);
	float tile = (1.0-smoothstep(.11,.24,chroma))*smoothstep(.34,.58,UV.y)*smoothstep(.23,.58,l);
	c = mix(c, vec3(l)*vec3(.86,.91,1.15),tile*.24);
	c = mix(vec3(l),c,1.13);
	c = (c-.48)*1.06+.48;
	vec3 dx = texture(TEXTURE, UV+vec2(TEXTURE_PIXEL_SIZE.x,0.)).rgb-texture(TEXTURE, UV-vec2(TEXTURE_PIXEL_SIZE.x,0.)).rgb;
	vec3 dy = texture(TEXTURE, UV+vec2(0.,TEXTURE_PIXEL_SIZE.y)).rgb-texture(TEXTURE, UV-vec2(0.,TEXTURE_PIXEL_SIZE.y)).rgb;
	float edge = smoothstep(.44,.96,max(length(dx),length(dy)));
	c = mix(c,vec3(.045,.038,.16),edge*.31*(1.-smoothstep(.74,1.,l)));
	float dots = 1.-smoothstep(.12,.32,length(fract(FRAGCOORD.xy/5.)-.5));
	c *= 1.0 - dots*.13*(1.-smoothstep(0.,.18,UV.y));
	COLOR = vec4(c,1.);
}
