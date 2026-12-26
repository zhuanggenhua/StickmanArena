shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform vec2 resolution;
uniform vec2 origin;
      uniform float age;
uniform float showFace;
uniform float showVeil;
      uniform float bodyScale = 1.0;
      
      float ramp(float a,float b,float t){return smoothstep(a,b,t);}
      void fragment(){
        vec2 p=(FRAGCOORD.xy-origin)/bodyScale;
        float r=length(p);
        // A radiometric falloff, growing from the actual face position. The
        // late optical veil affects the view, independently of the cast radius.
        float start=ramp(0.,.07,age), decay=1.-ramp(.40,.766667,age);
        float radius=mix(10.,210.,ramp(.025,.30,age));
        float halo=exp(-r*r/(radius*radius))*start*decay;
        float coreRadius=mix(12.,30.,ramp(0.,.20,age));
        float core=exp(-r*r/(coreRadius*coreRadius))*start*decay;
        // The original keeps a warm-grey shoulder while the opposite side is
        // almost white. A two-stage rise and a travelling recovery prevent a
        // repeated opaque white card during the strongest exposure.
        float screenX=FRAGCOORD.x/resolution.x;
        float cover=.83*ramp(.075,.366667,age)+.17*ramp(.366667,.533333,age);
        float recovery=1.-ramp(.59+.06*screenX,.70+.06*screenX,age);
        float shoulder=.86+.12*smoothstep(0.,1.,screenX);
        float veil=cover*recovery*shoulder*showVeil;
        float face=(1.-exp(-halo*1.6-core*4.))*showFace;
        float alpha=1.-(1.-face)*(1.-veil);
        vec3 warm=mix(vec3(1.,.98,.88),vec3(1.,1.,.98),max(core,veil));
        COLOR=vec4(warm*alpha,alpha);
      }
