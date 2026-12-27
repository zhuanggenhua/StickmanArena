// Generated from ninja-amaterasu.html V7 by tools/rig/bake_amaterasu.py
shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float pixel;
uniform float facing;
const bool tendrils=true;
varying vec2 uv;
varying float weight;
varying flat float id;
float rand(float x){return fract(sin(x*12.013+4.13)*3123.41);}
 void vertex(){
   id=UV.x;
   float k=UV.y,side=VERTEX.x;
   float t=clock,seed=rand(id),h=k/80.;
   vec2 xy;
   if(id<3.){
     float rate=(id==2.?-1.:1.);
     float phase=rate*(t*4.9+h*5.5)+id*.16-1.62;
     float span=114.+15.*id+10.*sin(h*6.+t*2.);
     float radius=span*(.75+.25*sin(h*3.14));
     float width=(id==0.?5.8:1.7)*sin(h*3.14159);
     if(tendrils){
       radius+=sin(h*13.+t*5.)*5.+sin(h*27.-t*8.)*2.;
       width*=.82+.26*sin(h*24.+t*7.)+.16*cos(h*49.-t*6.);
     }
     xy=vec2(radius*cos(phase),-h*329.-22.+sin(phase)*26.-(t-2.5)*43.);
     xy+=normalize(vec2(329.,-rate*radius*5.5*sin(phase)))*side*width;
     weight=smoothstep(1.23,1.45,t)*(1.-smoothstep(2.76,3.05,t))*smoothstep(-.35,.35,sin(phase)+.32);
     weight*=id==2.?.45:1.;
     uv=vec2(side,h);
   }else{
     float span=.44+.67*seed;
     float life=fract((t-1.1)/span+rand(id+6.));
     float x=(rand(id+37.)-.5)*287.;
     float speed=rand(id+80.);
     float size=(1.+8.*pow(rand(id+49.),2.))*sin(life*3.14159);
     float travel=life*(78.+231.*speed);
     xy=vec2(x+sin(life*5.+id)*34.,-travel+8.);
     uv=vec2(side,k*2.-1.);
     xy+=size*vec2(.67*uv.x+1.05*uv.y*sin(id+life*6.),uv.y*(1.32+seed*1.55));
     weight=smoothstep(1.01,1.38,t)*(1.-smoothstep(2.76,3.32,t));
   }

   VERTEX=xy*pixel*vec2(facing,1.);
}
void fragment(){
float rag=.16*sin(uv.y*7.+id)+.24*sin(uv.x*4.+uv.y*3.+id);
   float d=id<3.?abs(uv.x)+.09*sin(uv.y*119.):length(uv)+rag;
   float alpha=weight*(1.-smoothstep(.57,1.,d));
   COLOR=vec4(vec3(.017,.003,.01)+vec3(.085,0.,0.)*max(0.,rag*3.),alpha);
}
