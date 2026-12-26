shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_always,blend_premul_alpha,depth_test_disabled;
#include "source_hdr_transport.gdshaderinc"

uniform vec2 flash_origin;
uniform float age;
uniform vec2 viewport_pixels;uniform float source_pixel_scale;

      vec4 source_vertex(int source_vertex_id,int source_instance_id){vec4 clip_result=vec4(0.0);
        vec2 p=vec2(float((source_vertex_id<<1)&2),float(source_vertex_id&2));
        clip_result=vec4(p*2.-1.,0.,1.);
      return clip_result;}

      
      
      
      
      vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
        vec2 p=(sample_uv*viewport_pixels-flash_origin)*vec2(1.0,-1.0)*source_pixel_scale;
        float r=length(p),angle=atan(p.y,p.x);
        float progress=smoothstep(.035,.176,age);
        float peak=smoothstep(.026,.107,age)*(1.-smoothstep(.175,.310,age));
        float reach=mix(38.,1160.,progress);
        float front=1.-smoothstep(reach-reach*.13,reach+5.,r);
        const float aim[12]=float[12](.20,.72,1.12,1.53,1.91,2.29,2.73,3.08,3.41,3.78,4.68,5.35);
        const float widths[12]=float[12](.059,.079,.100,.035,.13,.070,.038,.111,.051,.034,.094,.055);
        float spikes=0.;
        for(int i=0;i<12;i++){
          float v=float(i);
          float edge=abs(mod(angle-aim[i]+3.14159265,6.2831853)-3.14159265);
          float width=widths[i]*(.51+.49*progress)+11./(r+62.);
          float rays=1.-smoothstep(width*.61,width*1.18,edge);
          float speed=.65+.35*fract(sin(v*428.7+8.)*294.27);
          float head=1.-smoothstep(reach*speed-45.,reach*speed+36.,r);
          spikes=max(spikes,rays*head);
        }
        float core=exp(-pow(length(p*vec2(.83,1.24))/(24.+108.*progress),2.));
        float charge=peak*front*(.32+.29*core);
        float white=peak*max(core,spikes);
        float opacity=clamp(charge*.77+white*.82,0.,.96);
        pixel_result=vec4(vec3(.62,.86,1.02)*charge+vec3(1.39,1.51,1.58)*white,opacity);
      return pixel_result;}
void vertex(){
vec4 point=source_vertex(int(UV.x),int(UV.y));
POSITION=vec4(point.xy,1.0,point.w);
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
