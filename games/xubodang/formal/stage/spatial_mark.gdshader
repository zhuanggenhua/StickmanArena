shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Actor-local floor plane. The back edge carries selection, the front
// carries the actual and forecast HP. Both share the same depth test.
uniform vec4 tint : source_color = vec4(0.);
uniform vec4 gauge; // fraction remaining, projected, enemy, selected

void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	float aa = clamp(fwidth(r)*.6,.003,.07);
	float line = 1.-smoothstep(.01,.01+aa,abs(r-.76));
	float brush = 1.-smoothstep(.012,.012+aa,abs(r-.86));
	brush *= smoothstep(.1,.8,abs(p.x)) * smoothstep(-.8,.2,p.y);
	float shade = smoothstep(.1,.8,r)*(1.-smoothstep(.78,.96,r));
	float glow = max(line,brush);
	vec3 ink = vec3(.026,.056,.09);
	vec3 rgb = mix(ink,tint.rgb,.15+.85*glow);
	float alpha = tint.a*max(shade*.54,glow)*(1.-smoothstep(.08,.4,p.y));

	vec2 q = vec2(p.x,p.y*1.35);
	float d = length(q)-.72;
	float angle = atan(q.x,max(.0001,q.y));
	float u = angle/2.38+.5;
	float feather = max(.003,fwidth(d)*.60);
	float rim = 1.-smoothstep(.121-feather,.121+feather,abs(d));
	float strip = step(0.,q.y)*rim*(1.-smoothstep(1.17,1.21,abs(angle)));
	float edge = max(.002,fwidth(u)*.5);
	float hp = 1.-smoothstep(gauge.x-edge,gauge.x+edge,u);
	float kept = 1.-smoothstep(gauge.y-edge,gauge.y+edge,u);
	vec3 gold = vec3(.99,.81,.51);
	vec3 blood = mix(vec3(.09,.74,.73),vec3(.95,.33,.16),gauge.z);
	vec3 pending = mix(vec3(.89,.28,.14),gold,gauge.z);
	vec3 fill = mix(vec3(.15,.20,.26),mix(pending,blood,kept),hp);
	fill = mix(fill,vec3(1.,.96,.8),step(.001,gauge.x-gauge.y)*(1.-smoothstep(.006,.016,abs(gauge.y-u))));
	fill += vec3(.23,.25,.22)*hp*(1.-smoothstep(.014,.033,abs(d+.044)));
	vec3 band = mix(ink,gold,gauge.w*(1.-smoothstep(.085,.103,abs(d))));
	band = mix(band,fill,1.-smoothstep(.057,.081,abs(d)));
	ALBEDO = mix(rgb,band,strip);
	ALPHA = max(alpha,strip);
}
