shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 tint : source_color;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	float aa = clamp(fwidth(r)*.6,.003,.07);
	float line = 1.-smoothstep(.01,.01+aa,abs(r-.76));
	float brush = 1.-smoothstep(.012,.012+aa,abs(r-.86));
	brush *= smoothstep(.1,.8,abs(p.x)) * smoothstep(-.8,.2,p.y);
	float shade = smoothstep(.1,.8,r)*(1.-smoothstep(.78,.96,r));
	float glow = max(line,brush);
	ALBEDO = mix(vec3(.02,.04,.07),tint.rgb,.15+.85*glow);
	ALPHA = tint.a*max(shade*.54,glow)*(1.-smoothstep(.08,.4,p.y));
}
