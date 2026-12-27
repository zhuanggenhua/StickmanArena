shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 tint : source_color;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	float angle = atan(p.y,p.x);
	float aa = clamp(fwidth(r)*.6,.003,.07);
	float rim = 1.-smoothstep(.018,.018+aa,abs(r-.78));
	float sparks = smoothstep(.925,.99,cos(angle*24. - TIME*1.8));
	float ticks = 1.-smoothstep(.008,.008+aa,abs(r-.88));
	float edge = ticks * step(-.35,cos(angle*4. - TIME*.3));
	float star = (1.-smoothstep(.008,.126,abs(r-.8))) * sparks;
	float shade = smoothstep(.43,.78,r)*(1.-smoothstep(.78,.98,r));
	float line = max(max(edge,rim),star);
	ALBEDO = mix(vec3(.02,.01,.02),tint.rgb,.35+.65*line);
	ALPHA = tint.a*max(shade*.42,line)*(1.-smoothstep(.1,.47,p.y));
}
