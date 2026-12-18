shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_add;
uniform float tick;

// Taper each side independently. Widths are in local spark space.
float shard(vec2 p,vec2 a,vec2 b,float w){
 vec2 v=b-a;
 float t=dot(p-a,v)/dot(v,v);
 float edge=dot(p-a,normalize(vec2(-v.y,v.x)));
 float k=clamp(t,0.,1.);
 float span=.83*w*min(k*2.6,(1.-k)*1.62);
 return length(vec2((t-k)*length(v),edge))-span;
}
float forked(vec2 p,vec2 a,vec2 b,float w,float side){
 vec2 v=b-a;
 vec2 n=normalize(vec2(-v.y,v.x))*side*w;
 float d=shard(p,a,b,w);
 d=min(d,shard(p,a+.16*v,a+.73*v+n*1.55,w*.64));
 d=min(d,shard(p,a+.32*v,a+.84*v-n*1.12,w*.42));
 return d;
}
void fragment(){
 vec2 p=(UV-.5)*236.;
 float d;
 if(tick<4.){
  d=forked(p,vec2(-2.,0.),vec2(-44.,-56.),5.3,1.);
  d=min(d,forked(p,vec2(1.,-1.),vec2(18.,-60.),5.1,-1.));
  d=min(d,forked(p,vec2(1.,1.),vec2(40.,-38.),4.8,1.));
  d=min(d,forked(p,vec2(2.,1.),vec2(-36.,22.),4.3,-1.));
  d=min(d,shard(p,vec2(-4.,-3.),vec2(26.,12.),2.8));
  d=min(d,shard(p,vec2(0.),vec2(-29.,-24.),3.8));
  d=min(d,length(p)-4.);
 }else if(tick<8.){
  d=forked(p,vec2(-8.,-9.),vec2(-77.,-68.),5.2,1.);
  d=min(d,forked(p,vec2(4.,-8.),vec2(23.,-93.),5.7,1.));
  d=min(d,forked(p,vec2(8.,-1.),vec2(92.,-48.),5.,1.));
  d=min(d,forked(p,vec2(-5.,4.),vec2(-72.,60.),5.4,-1.));
  d=min(d,forked(p,vec2(3.,4.),vec2(57.,40.),3.6,1.));
  d=min(d,shard(p,vec2(-14.,-4.),vec2(-57.,-26.),2.5));
  d=min(d,shard(p,vec2(10.,-6.),vec2(43.,-38.),1.3));
 }else{
  d=shard(p,vec2(-28.,-21.),vec2(-80.,-67.),2.4);
  d=min(d,shard(p,vec2(-18.,-34.),vec2(-45.,-61.),1.7));
  d=min(d,shard(p,vec2(12.,-35.),vec2(29.,-100.),1.8));
  d=min(d,shard(p,vec2(22.,-30.),vec2(49.,-73.),2.1));
  d=min(d,shard(p,vec2(30.,-2.),vec2(99.,-43.),2.8));
  d=min(d,shard(p,vec2(27.,26.),vec2(64.,55.),2.6));
  d=min(d,shard(p,vec2(-25.,26.),vec2(-75.,66.),3.4));
  d=min(d,shard(p,vec2(-28.,29.),vec2(-50.,53.),1.8));
 }
 float dist=max(0.,d);
 float core=1.-smoothstep(-1.0,.3,d);
 vec3 halo=vec3(.005,.28,.92)*exp(-dist*.78)+vec3(.0,.04,.22)*exp(-dist*.38);
 ALBEDO=mix(halo,vec3(.98,1.,1.),core);
 ALPHA=clamp((13.-tick)*50./256.,0.,1.)*(1.-smoothstep(6.,10.,dist));
}