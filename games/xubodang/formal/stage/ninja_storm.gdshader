shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float phase;
uniform float flight;
uniform float tilt = 0.62;
uniform float fade = 1.0;
uniform float form = 1.0;

void fragment() {
    vec2 uv = UV*2.0-1.0;
    vec2 p = uv / vec2(1.0,tilt);
    float r = length(p);
    float d = length(uv);
    float a = atan(p.y,p.x+0.00001);
    float spin = phase*10.8;
    // The trailing edge hooks back. A thin strip follows each tip.
    float turn = a - spin + r*r*0.78;
    float sector = fract(turn*0.63662+0.5)-0.5;
    float width = 0.37*pow(max(0.0,1.0-r),1.14);
    float blade = abs(sector)-width;
    float edge = 0.012/max(r,0.12);
    float ink = (1.0-smoothstep(-edge,edge,blade))*(1.0-smoothstep(0.90,0.99,r));
    float ridge = (1.0-smoothstep(0.0,edge*1.6,abs(sector+width+0.065)))*smoothstep(.34,.57,r)*(1.0-smoothstep(.64,.88,r));
    float band = max(0.,cos(4.*turn+2.4));
    float arc = (1.0-smoothstep(.001,.023,abs(r-.74-.13*sin(4.*turn))))*band;
    float haze = max(0.,1.-r)*.72;
    float wake = (1.-smoothstep(.01,.08,abs(uv.y+.16*uv.x*uv.x)))*smoothstep(.28,.60,-uv.x);
    wake *= (1.-smoothstep(.62,.98,-uv.x))*flight;
    float wind = max(wake,form*max(ink,max(ridge,max(arc,haze))));
    vec3 col = mix(vec3(.026,.40,.95),vec3(.42,.94,1.),clamp(smoothstep(.0,.8,r)+ridge+wake,0.,1.));
    col = mix(col,vec3(.93,1.,1.),(1.-smoothstep(-edge*2.,.001,blade))*smoothstep(-.19,.07,sector));
    float glow = exp(-d*d*9.);
    float ball = 1.-smoothstep(.191,.21,d);
    float b = atan(uv.y,uv.x+.0001)+spin*1.37;
    float streak = pow(max(0.,cos(b*3.+d*37.)),4.);
    vec3 core = mix(vec3(.03,.45,1.),vec3(.82,1.,1.),1.-smoothstep(.07,.21,d));
    core += vec3(.38,.48,.55)*(.28+streak+smoothstep(.17,.202,d));
    ALBEDO = mix(col+vec3(.0,.18,.35)*glow,core,ball);
    ALPHA = fade*max(max(wind,glow*.78),ball);
}
