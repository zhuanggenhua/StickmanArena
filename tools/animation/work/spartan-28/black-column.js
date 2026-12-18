// Depth slices through one rising plume. The arena supplies the world position,
// depth test, periodic noise, cast clock and premultiplied blending.
const column=program(gl,`#version 300 es
 uniform mat4 vp;
 uniform vec3 body;
 out vec3 local;
 void main(){
   const vec2 corners[6]=vec2[6](vec2(-1,0),vec2(1,0),vec2(1,1),vec2(-1,0),vec2(1,1),vec2(-1,1));
   vec2 uv=corners[gl_VertexID];
   local=vec3(uv.x*187.,uv.y*435.,(float(gl_InstanceID)-3.5)*22.);
   gl_Position=vp*vec4(body+local*vec3(1.,-1.,1.),1.);
 }`,`#version 300 es
 precision highp float;
 in vec3 local;
 uniform sampler2D flow;
 uniform float age,power,residue,exit;
 out vec4 O;
 float n(vec2 u){return texture(flow,u).r-.5;}
 void main(){
   float h=local.y,z=local.z,x=local.x;
   float rise=smoothstep(0.,.245,age);
   float lift=smoothstep(.26,.96,exit);
   float shrink=smoothstep(1.38,1.97,age);
   float opening=exp(-pow(abs(age-.305)*5.8,2.));
   float r=(70.+opening*24.-33.*shrink)*(1.-.5*exit)*(.5+.5*smoothstep(0.,.265,age));
   float drift=h-age*302.;
   float phase=fract(sin(z*1.37)*173.41);
   vec2 uv=vec2(x*.0048+z*.0016,drift*.0055+phase*.43);
   float eddy=n(uv*.83+vec2(.13*age,z*.001));
   float fine=n(uv*vec2(3.5,2.2)+vec2(.04*age,-.23*age));
   float offset=eddy*55.+fine*12.;
   float stream=n(vec2((x+offset)*.013+z*.002,(drift-age*87.)*.0058+phase));
   float curls=n(vec2((x+offset+stream*19.)*.026+z*.003,drift*.013));
   float strands=stream+.46*curls+.24*fine;
   float radial=length(vec2(x+offset*.45,z*1.12));
   float billow=n(vec2(x*.0065+.17,drift*.008+fine*.12));
   float fringe=smoothstep(.28,.95,radial/r);
   float depth=r+fringe*(strands*70.+billow*72.+eddy*35.)-radial;
   float front=rise*510.-h+strands*115.-radial*2.3;
   float erosion=h-450.*lift+(strands+billow)*205.+42.;
   float density=smoothstep(-6.,4.,depth)*smoothstep(-8.,12.,front)*smoothstep(-10.,9.,erosion);
   float base=1.-smoothstep(20.,148.,h);
   float tongues=smoothstep(-4.,5.,(1.-abs(x)/155.)*62.+strands*155.+billow*90.-h);
   tongues*=1.-smoothstep(80.,163.,radial);
   float cover=max(density*power,tongues*residue*base);
   if(cover<.005)discard;
   // Crimson lies inside the black mantle. The nearer slices break it up
   // into long irregular streaks, rather than wrapping around the column.
   float heat=1.-abs(x+offset*.68)/max(1.,r)+strands*1.15+eddy*.48;
   float red=smoothstep(.13,.72,heat)*(1.-base*.65);
   float vein=smoothstep(.94,1.32,heat)*smoothstep(-.13,.09,stream);
   vec3 pigment=vec3(.013,.002,.009)+vec3(.40,.003,.009)*red+vec3(.26,.005,.006)*vein;
   float ink=smoothstep(.025,.16,strands+.14*eddy+.15*abs(x)/r);
   pigment*=1.-.97*ink*smoothstep(-8.,55.,z);
   pigment*=.50+.50*smoothstep(.15,.65,age);
   float alpha=cover*(.44+.46*ink)*mix(1.,.78,fringe);
   O=vec4(pigment*alpha,alpha);
 }`);
