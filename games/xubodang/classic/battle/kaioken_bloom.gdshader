// Generated from the original sourceBloom.
shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform int pass_index;
    uniform sampler2D source : filter_linear, repeat_disable;
uniform sampler2D detail : filter_linear, repeat_disable;
    uniform vec2 destinationSize;
    uniform float scale;
    
    vec3 median(vec3 a,vec3 b,vec3 c){return clamp(a,min(b,c),max(b,c));}
    float brightest(vec3 c){return max(c.r,max(c.g,c.b));}
    vec3 linearize(vec3 c){
      return max(c,0.)*(.012522878+c*(.682171111+.305306011*c));
    }
    vec3 tent(vec2 uv,vec2 texel){
      vec3 blur=vec3(0.);
      for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
        vec2 d=vec2(float(x),float(y));
        blur+=texture(source,uv+d*texel).rgb*float((2-abs(x))*(2-abs(y)));
      }
      return blur/16.;
    }
    void fragment(){
      vec2 uv=UV;
      vec2 texel=1./vec2(textureSize(source,0));
      vec3 color;
      if(pass_index==0){
        vec2 p=uv-.5*texel;
        vec2 dx=vec2(texel.x,0.),dy=vec2(0.,texel.y);
        vec3 lateral=median(texture(source,p).rgb,texture(source,p+dx).rgb,texture(source,p-dx).rgb);
        vec3 light=linearize(median(lateral,texture(source,p+dy).rgb,texture(source,p-dy).rgb));
        const float threshold=1.24,knee=threshold*.5;
        float level=brightest(light);
        float bend=clamp(level-threshold+knee,0.,2.*knee);
        color=light*max(bend*bend/(4.*knee),level-threshold)/max(level,.0001);
      }else if(pass_index<3){
        color=vec3(0.);
        float total=0.;
        for(int y=-1;y<=1;y+=2)for(int x=-1;x<=1;x+=2){
          vec3 light=texture(source,uv+texel*vec2(float(x),float(y))).rgb;
          float weight=pass_index==1?1./(1.+brightest(light)):1.;
          color+=light*weight;
          total+=weight;
        }
        color/=total;
      }else{
        vec3 glow=tent(uv,texel*scale);
        vec3 base=texture(detail,uv).rgb;
        color=pass_index==3?base+glow:pow(clamp(linearize(base)+.5*glow,0.,1.),vec3(1./2.4))*1.055-.055;
      }
      COLOR=vec4(max(color,0.),1.);
    }