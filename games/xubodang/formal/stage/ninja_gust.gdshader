shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform float phase;
uniform float fade;
uniform float pulse;
uniform bool cut = false;

void fragment() {
    vec2 p = UV*2.-1.;
    float r = length(p);
    float a = atan(p.y,p.x+.0001);
    float t = phase;
    float bright;
    float opacity;
    if (cut) {
        // A short tangential flash on the actual damage recipient.
        float u = a - t*5. + .56*r;
        float split = abs(sin(u))*r;
        bright = 1.-smoothstep(.005,.064*(1.-min(1.,r))+.015,split);
        bright += (1.-smoothstep(.00,.025,abs(sin(u+1.7))*r))*max(0.,1.-r*1.4);
        opacity = (bright+exp(-r*5.))*(1.-smoothstep(.61,1.,r));
    } else {
        // Broken shell, crossing high-speed currents, translucent interior.
        float rim = abs(r-.76);
        float swirl = cos(a*4.+t*19.+r*12.);
        float shell = exp(-rim*24.)*(.72+.28*swirl);
        float arc = 0.;
        for(int i=0; i<3; i++){
            float k = float(i);
            float angle = .4*k-.52+.11*sin(t*7.+k);
            vec2 v = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*p;
            v.y += .14*(k-1.);
            float line = length(v*vec2(1.,2.8))-.92+k*.087;
            float sweep = max(0.,sin(atan(v.y*2.8,v.x+.0001)*2.+k*3.+t*21.));
            arc = max(arc, (1.-smoothstep(.003,.018+.043*sweep,abs(line)))*(.16+.84*sweep));
        }
        float spikes = pow(max(0.,cos(23.*a+sin(a*17.)*4.+r*1.5+t*3.)),16.)*smoothstep(.42,.74,r);
        float light = (pulse+.46*exp(-8.*abs(t-.17)))*exp(-r*r*4.5);
        float edge = 1.-smoothstep(.71,.78,r);
        float inner = pow(r,3.)*edge*(.48+.23*swirl);
        bright = shell+arc+light+inner+spikes*.58;
        opacity = (bright + (.22+.27*pulse)*(1.-smoothstep(.70,.79,r)) + .20*exp(-rim*6.))*(1.-smoothstep(.91,1.,r));
    }
    ALBEDO = mix(vec3(.035,.46,1.),vec3(.53,.98,1.),smoothstep(.04,.48,bright)) + vec3(.58,.24,.15)*smoothstep(.45,.92,bright);
    ALPHA = clamp(opacity,0.,cut ? 1. : .72+.25*smoothstep(.48,.84,r))*fade;
}
