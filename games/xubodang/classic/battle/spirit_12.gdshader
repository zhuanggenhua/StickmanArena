shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform mat4 source_transform;
uniform float age;
uniform float groundY;
varying vec2 interpolated_stamp;
varying float interpolated_visibility;
varying float interpolated_height;
varying flat float interpolated_arm;

      
      
      
      
      
      
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 stamp,out float visibility,out float height,out float arm){vec4 clip_result=vec4(0.0);
        const vec2 corner[6]=vec2[6](vec2(0,-1),vec2(1,-1),vec2(1,1),vec2(0,-1),vec2(1,1),vec2(0,1));
        const float steps=90.;
        vec2 c=corner[source_vertex_id%6];
        float t=(float(source_vertex_id/6)+c.x)/steps;
        arm=float(source_instance_id);
        float group=mod(arm,3.),back=floor(arm/3.);
        float born=.40+.065*group+.075*back;
        float live=smoothstep(born,born+.28,age);
        float fall=smoothstep(1.25,2.59,age);
        float span=mix(.68,1.91,live)-.91*fall;
        float s=t*t*(.30+.70*t);
        float r=.18+(span-.18)*s;
        float spin=age*3.85+.50*age*age;
        float angle=group*2.0944-.26+spin-2.75*log(.31+r)+.22*back;
        float taper=smoothstep(0.,.27,t)*(1.-smoothstep(.81,1.,t));
        float width=(.108+.102*t+.035*cos(18.*t+group))*taper;
        vec2 unit=vec2(cos(angle),sin(angle));
        vec2 slice=unit+c.y*vec2(-unit.y,unit.x)*.14;
        vec2 world=unit*r+slice*c.y*width;
        float roll=(.12+.24*taper+.09*sin(8.0*t+group)+.052*c.y)*(1.-.47*fall);
        height=roll*(.8+.19*back);
        float dustY=groundY+height;
        stamp=vec2(t,c.y);
        visibility=live*(1.-smoothstep(1.53+.10*group,2.54+.045*group,age))*(.82-.34*back)*taper;
        clip_result=source_transform*vec4(world.x-.17,dustY,world.y,1.);
      return clip_result;}

      
      
      
      
      
      
      vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
        float t=interpolated_stamp.x,edge=abs(interpolated_stamp.y);
        float roll=.60+.23*sin(43.*t+interpolated_arm*2.4-age*4.1)+.16*sin(97.*t-interpolated_arm+age*3.8);
        float tuft=sin(181.*t+interpolated_arm*5.+interpolated_stamp.y*10.)*.5+.5;
        float margin=(.75+.20*roll)-.12*tuft;
        float dust=1.-smoothstep(margin-.38,margin,edge);
        float albedo=smoothstep(-.70,.69,-interpolated_stamp.y+roll*.37);
        float decay=smoothstep(1.16,2.52,age);
        vec3 shade=mix(vec3(.040,.226,.32),vec3(.018,.078,.12),decay);
        vec3 crown=mix(vec3(.65,1.31,1.48),vec3(.09,.51,.69),decay);
        float streak=exp(-pow((interpolated_stamp.y+.18+.14*roll)/.23,2.))*roll;
        float alpha=interpolated_visibility*dust*(.64+.36*roll);
        vec3 light=mix(shade,crown,albedo)*(.88+.14*tuft+.22*interpolated_height)
          +vec3(.60,1.21,1.37)*streak*(1.-decay)*.61;
        pixel_result=vec4(light*alpha,alpha);
      return pixel_result;}
void vertex(){
vec2 local_stamp;
float local_visibility;
float local_height;
float local_arm;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_stamp,local_visibility,local_height,local_arm);
interpolated_stamp=local_stamp;
interpolated_visibility=local_visibility;
interpolated_height=local_height;
interpolated_arm=local_arm;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
