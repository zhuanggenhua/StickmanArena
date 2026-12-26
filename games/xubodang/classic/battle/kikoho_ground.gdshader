shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float age;
uniform float flash;
uniform float fade;
      float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
      void fragment(){vec2 uv=UV*2.0-1.0;
        float jag=h(floor(uv*34.));
        float border=max(abs(uv.x),abs(uv.y))+(jag-.5)*.045;
        float pit=1.-smoothstep(.736,.768,border);
        float rim=smoothstep(.717,.77,border)*(1.-smoothstep(.80,.86,border));
        float rubble=h(floor(uv*43.)+19.);
        float ledge=rim*(.56+.36*rubble);
        float event=smoothstep(0.,.055,age)*(1.-smoothstep(2.65,3.62,age))*fade;
        float innerLip=smoothstep(.47,.73,border)*step(abs(uv.x)*.91,-uv.y);
        float strata=h(vec2(floor(uv.x*48.),floor(uv.y*13.)));
        vec3 deep=mix(vec3(.010,.009,.015),vec3(.25,.19,.133),innerLip*(.41+.59*strata));
        vec3 edge=mix(vec3(.19,.147,.121),vec3(.53,.47,.35),rubble);
        float fracture=pow(1.-abs(sin(uv.x*41.+uv.y*13.+jag*.45)),19.)*rim;
        vec3 col=deep*pit*.96+edge*ledge*(1.-pit)-vec3(fracture*.09)+vec3(.64,.25,.052)*flash*(rim+pit*.17);
        ALBEDO=transported(max(col,vec3(0.0))*event);ALPHA=max(pit*.97,ledge)*event;
      }