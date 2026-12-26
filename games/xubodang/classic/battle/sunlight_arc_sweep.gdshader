shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 events;

// Angular after-images follow the authored grip, not a circle about the body.
void fragment() {
	float tick = floor(events.x*60.0+.00001);
	float lag = tick-UV.x;
	if (lag < .0 || lag > 7.0) discard;
	float radius = UV.y;
	float age = lag/7.;
	float fall = (1.-smoothstep(78.7,83.,UV.x));
	float band = radius/(2.98-.78*age);
	float shade = fract(band*13. + .21*sin(UV.x*7.) + .05*events.x);
	float rip = (.27+.73*shade)*age;
	float blade = smoothstep(.10,.32,band)*(1.-smoothstep(.90,1.02,band+rip*.22));
	float lip = 1.-smoothstep(.01,.035,abs(band-.874+rip*.1));
	float echo = (1.-smoothstep(.0,.022,abs(band-.78+rip*.22)))*step(.41,shade);
	float glint = smoothstep(.19,.38,band)*(1.-smoothstep(.07,.23,age));
	vec3 gold = mix(vec3(1.02,.43,.0),vec3(1.07,.88,.046),1.-age);
	vec3 light = mix(gold,vec3(1.32,1.29,1.11),max(lip,glint));
	ALBEDO = transported(light);
	ALPHA = clamp((blade*(.81-age)+lip+echo)*(1.-smoothstep(.51,1.,age)),0.,1.)
		*fall*smoothstep(74.,76.,UV.x);
}
