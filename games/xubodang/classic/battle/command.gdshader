shader_type canvas_item;
render_mode unshaded;
uniform bool highlight;
varying float opacity;

void vertex() {
	opacity = COLOR.a;
}

float mask_at(vec4 t, vec2 uv) {
	return t.a * max(t.r,max(t.g,t.b)) * float(all(greaterThanEqual(uv,vec2(0.))) && all(lessThanEqual(uv,vec2(1.))));
}

void fragment() {
	vec2 uv = (UV-.5)*1.15+.5;
	vec2 px = fwidth(uv);
	vec2 a = px*.26;
	vec2 b = vec2(a.x,-a.y);
	float fill = .25*(mask_at(texture(TEXTURE,uv+a),uv+a)+mask_at(texture(TEXTURE,uv-a),uv-a)+mask_at(texture(TEXTURE,uv+b),uv+b)+mask_at(texture(TEXTURE,uv-b),uv-b));
	float edge = fill;
	for(int i=0;i<12;i++) {
		float angle = float(i)*TAU/12.;
		vec2 point = uv+vec2(cos(angle),sin(angle))*px*2.8;
		edge = max(edge,mask_at(texture(TEXTURE,point),point));
	}
	vec3 ink = vec3(.028,.055,.218);
	vec3 line = highlight ? ink : vec3(1.);
	vec3 face = highlight ? vec3(1.,.885,.035) : ink;
	COLOR = vec4(mix(line,face,fill),opacity*edge);
}
