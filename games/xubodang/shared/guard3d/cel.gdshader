shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 dye:source_color;
uniform bool collar;
uniform bool shoulder;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
 vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL,0.)).xyz);
 float d=dot(n,normalize(vec3(-.5,.85,.46)));
 vec3 base=dye.rgb;
 if(collar && local.z>0.){
   float h=shoulder?local.y*12.+57.:local.y*56.+31.;
   float x=shoulder?local.x*24.:local.x;
   float v=abs(x)-(h-32.)*.47;
   if(v<1.) base=v>-.7?vec3(.004,.003,.009):vec3(.014,.046,.32);
 }
 vec3 c=base*mix(vec3(.64,.65,.79),vec3(1.),smoothstep(-.10,-.06,d));
 c+=vec3(.09,.067,.045)*smoothstep(.81,.85,d);
 ALBEDO=mix(vec3(.003,.002,.009),c,smoothstep(.15,.23,abs(dot(NORMAL,VIEW))));
}
