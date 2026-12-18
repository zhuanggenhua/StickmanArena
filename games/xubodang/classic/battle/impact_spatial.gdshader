shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float age=0.;
float tooth(vec2 p,vec2 axis,float reach,float width,float gap){
 float u=dot(p,axis);
 float hw=width*(1.-u/reach)*min(1.,.5+u/.09);
 return min(min(u-gap,reach-u),hw-abs(dot(p,vec2(-axis.y,axis.x))));
}
void fragment(){
 vec2 p=UV*2.-1.;
 float f=floor(age*5.5+.01);
 float size=f<2.? .78:(f<3.?1.12:(f<4.?1.:1.1));
 float weight=f<3.?1.:(f<4.?.72:.30);
 float gap=f<2.?-.05:(f<3.?.052:(f<4.?.16:.36));
 float d=.095*weight-length(p)-max(0.,gap);
 d=max(d,tooth(p,vec2(0.63660,-0.77120),0.94021*size,0.06146*weight,gap));
 d=max(d,tooth(p,vec2(0.78739,-0.61645),0.56540*size,0.04382*weight,gap));
 d=max(d,tooth(p,vec2(0.99774,-0.06713),0.56621*size,0.05754*weight,gap));
 d=max(d,tooth(p,vec2(0.91897,0.39433),0.30498*size,0.03811*weight,gap));
 d=max(d,tooth(p,vec2(0.61204,0.79083),0.50509*size,0.06831*weight,gap));
 d=max(d,tooth(p,vec2(0.14952,0.98876),0.35477*size,0.04682*weight,gap));
 d=max(d,tooth(p,vec2(-0.08512,0.99637),0.64061*size,0.06289*weight,gap));
 d=max(d,tooth(p,vec2(-0.66703,0.74503),0.43671*size,0.03708*weight,gap));
 d=max(d,tooth(p,vec2(-0.93038,0.36660),0.58523*size,0.07122*weight,gap));
 d=max(d,tooth(p,vec2(-0.99940,-0.03456),0.33671*size,0.04717*weight,gap));
 d=max(d,tooth(p,vec2(-0.96589,-0.25897),0.49670*size,0.06687*weight,gap));
 d=max(d,tooth(p,vec2(-0.79261,-0.60973),0.29029*size,0.04378*weight,gap));
 d=max(d,tooth(p,vec2(-0.15546,-0.98784),0.79343*size,0.06605*weight,gap));
 d=max(d,tooth(p,vec2(0.26198,-0.96507),0.53742*size,0.04526*weight,gap));
 float aa=fwidth(p.y)*.55;
 ALBEDO=mix(vec3(.35,.085,.032),vec3(1.,.95,.81),smoothstep(-.012,.003,d));
 ALPHA=smoothstep(-.012-aa,-.012+aa,d)*(1.-smoothstep(3.5,5.,f));
}