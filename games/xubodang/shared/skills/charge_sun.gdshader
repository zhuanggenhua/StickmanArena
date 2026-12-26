shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float phase;
uniform float brightness = 1.0;
varying float floor_layer;
void vertex() {
	floor_layer = abs(NORMAL.y)>0.8 ? 1.0 : (abs(NORMAL.y)>0.02 ? 2.0 : 0.0);
}
void fragment() {
	vec2 p = UV*2.0-1.0;
	float t = phase;
	float r = length(p);
	float a = atan(p.y,p.x+0.00001);
	float hit = exp(-pow(abs(t-0.49)*20.0,2.0));
	float intensity;
	if (floor_layer > 1.5) {
		float h = 1.0-UV.y;
		float angle = UV.x*6.283185;
		float drift = angle + 0.77*h + 0.04*sin(6.0*angle+5.0*h-11.0*t);
		float lift = smoothstep(0.09,0.44,t);
		float pulse = 0.45+0.55*smoothstep(0.34,0.51,t);
		float lanes = pow(max(0.0,cos(drift*17.0+sin(drift*5.0))),12.0);
		float wisps = pow(max(0.0,cos(drift*7.0-3.0*t)),4.0);
		float flick = pow(max(0.0,cos(8.0*h-23.0*t+9.0*angle)),5.0);
		float streak = pow(max(0.0,cos(19.0*angle+1.4*sin(h*4.0+angle*5.0+t*5.0))),22.0)
			*pow(max(0.0,sin(h*23.0-38.0*t+angle*6.0+sin(angle*7.0))),22.0);
		float dust = pow(max(0.0,cos(37.0*angle+sin(6.0*h+11.0*t))),12.0)
			*pow(max(0.0,sin(63.0*h-49.0*t+19.0*angle)),28.0);
		float plume = (0.09+wisps*0.28+lanes*0.58)*(0.32+flick)
			*(1.0-smoothstep(0.0,0.68+0.12*sin(7.0*angle),h));
		intensity = (plume*1.4+dust*1.55+streak*1.24+0.36*exp(-h*10.0))
			*lift*pulse*(1.0-smoothstep(0.68+0.18*h,0.84+0.16*h,t))
			*smoothstep(0.0,0.07,h)*(1.0-smoothstep(0.76,1.0,h))
			*(FRONT_FACING ? 0.56 : 1.0);
	} else if (floor_layer > 0.5) {
		float spread = 0.56*smoothstep(0.04,0.23,t)+0.44*smoothstep(0.42,0.56,t);
		float grain = sin(13.0*a+17.0*t)+0.6*sin(29.0*a-41.0*t)+0.4*sin(53.0*a+22.0*t);
		float d = r - (0.13+0.57*spread+0.009*grain);
		float glints = pow(max(0.0,cos(a*18.0-t*19.0+grain)),9.0);
		float band = exp(-abs(d)*100.0)*(0.77+0.27*grain) + exp(-abs(d)*15.0)*0.37;
		intensity = (band+glints*exp(-abs(d)*19.0)*1.6+exp(-r*r*6.0)*(0.3+hit))
			*smoothstep(0.05,0.25,t)*(1.0-smoothstep(0.72,0.91,t));
	} else {
		float flicker = 0.9+0.10*sin(t*57.0);
		float ray = pow(abs(cos(a*2.0)),22.0)*exp(-r*4.5);
		float torch = max(0.0,-p.y)*2.0;
		float flame = exp(-abs(p.x+torch*0.025*sin(p.y*17.0+t*45.0))*16.0)
			*(1.0-smoothstep(0.06,0.76+0.15*sin(46.0*t),torch))*step(p.y,0.0);
		float embers = pow(max(0.0,cos(a*21.0+sin(a*7.0))),48.0)*pow(max(0.0,sin(r*11.0-t*26.0+5.0*a)),13.0);
		intensity = (exp(-r*5.5)*1.5+exp(-r*r*105.0)*2.0+ray*1.5+flame*1.9+embers*0.53)
			*flicker*(1.0+hit)*(1.0-smoothstep(0.55,0.96,r))
			*smoothstep(0.30,0.39,t)*(1.0-smoothstep(0.72,0.79,t));
	}
	ALBEDO = brightness * mix(vec3(1.0,0.46,0.04),vec3(1.0,0.94,0.64),smoothstep(0.3,1.6,intensity));
	ALPHA = clamp(intensity,0.0,1.0);
}
