shader_type canvas_item;
render_mode unshaded;
uniform float focus;
uniform bool aiming;
uniform bool reading;
uniform bool skylight;

void fragment() {
	vec3 c = texture(TEXTURE,UV).rgb;
	vec2 v = abs(UV-.5)*2.;
	float edge = smoothstep(.6,1.38,length(v));
	float shade = .21*edge + .20*smoothstep(.79,1.,v.x) + .17*smoothstep(.65,1.,v.y);
	if (skylight) {
		c *= 1.-edge*(.09+focus*.27);
	} else {
		c *= 1.0 - min(.76,shade+focus*edge*.38);
	}
	float corner = length((UV-vec2(.03,.03))*vec2(4.9,4.4));
	c = mix(c,vec3(.025,.075,.12),.79*(1.-smoothstep(.18,1.12,corner))*(1.-focus));
	if (reading) c *= .40-.11*edge;
	if (aiming) {
		float falloff = smoothstep(.26,.93,UV.y);
		c *= (1.-.11*falloff)*(1.-.32*edge);
	}
	COLOR = vec4(c,1.);
}
