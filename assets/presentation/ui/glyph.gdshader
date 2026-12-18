shader_type canvas_item;
render_mode unshaded;

varying vec4 glyph_color;

void vertex() {
	glyph_color = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	float coverage = original.a * max(max(original.r, original.g), original.b);
	COLOR = vec4(glyph_color.rgb, glyph_color.a * coverage);
}
