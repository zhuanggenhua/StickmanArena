shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform float tick;
uniform float seconds;
uniform float surge;
uniform float shell;
uniform bool ground = false;
uniform bool paired = false;
varying float height_above_floor;

void vertex(){
	height_above_floor = MODEL_MATRIX[3].y + VERTEX.y*INV_VIEW_MATRIX[1].y;
	if(!ground){
		vec4 center = MODELVIEW_MATRIX * vec4(0.,0.,0.,1.);
		POSITION = PROJECTION_MATRIX * (center+vec4(VERTEX.xy,0.,0.));
	}
}

float stroke(float x,float w){
	return 1.-smoothstep(.25*w,w,abs(x));
}

float seed(float x){return fract(sin(x*41.23)*4382.51);}

void fragment(){
	vec2 p = UV*2.-1.;
	float f = tick;
	float t = seconds;
	float gather = smoothstep(.8,4.,f)*(1.-smoothstep(8.,11.,f));
	float dash = smoothstep(10.,17.,f)*(1.-smoothstep(26.,38.,f));
	if(paired) dash *= 1.-smoothstep(20.,28.,f);
	float press = (paired ? smoothstep(24.,32.,f) : smoothstep(34.,42.,f))*(1.-smoothstep(67.,74.,f));
	float blast = smoothstep(66.,73.,f)*(1.-smoothstep(74.,83.,f));
	float age = max(f-69.,0.)/60.;
	vec3 ice = vec3(.42,.95,1.);
	vec3 white = vec3(.96,1.,1.);
	vec3 c = ice;
	float alpha = 0.;
	if(ground){
		// Foot scuff and a pair of low spiralling streaks that outlive the orb.
		float x = p.x;
		float wave = (1.-smoothstep(.16,.92,abs(x)));
		float tail = smoothstep(9.,18.,f)*(1.-smoothstep(19.,36.,f));
		float follow = smoothstep(37.,54.,f)*(1.-smoothstep(90.,119.,f));
		float trail = 0.;
		for(int i=0;i<5;i++){
			float k = float(i);
			float z = p.y-.38*sin(3.4*x+t*10.+k*1.25)*(.49+abs(x));
			float flow = .5+.5*sin(6.*x-t*18.+3.*k);
			trail = max(trail,stroke(z,.018+.044*flow)*flow);
		}
		float dirt = exp(-7.*abs(p.y+.18*sin(10.*x+f*.24)))*smoothstep(.0,.32,-x);
		float ring = stroke(length(p*vec2(1.,.64))-.33-.69*age,.038);
		c = mix(vec3(.99,.85,.64),white,follow);
		alpha = wave*(tail*(.72*trail+.67*dirt)+follow*(.83*trail+.27*dirt)+ring*blast);
		float scuff = length(p*vec2(1.,.42));
		alpha += gather*stroke(scuff-.14-.5*fract(.2-t*1.9),.024)*wave*.48;
		float grit = stroke(length(vec2(x-.42,p.y*.51))-.13-.48*(1.-surge),.048);
		alpha += surge*wave*(.82*grit+.28*dirt);
	}else{
		// Keep the opaque core between palm and ribs. Let the transparent
		// bow waves, rather than a bigger core, carry the force past the body.
		float size = shell*(1.+.28*blast);
		size *= .14+.86*smoothstep(1.,7.8,f)+.19*gather;
		float r = length(p)/size;
		float a = atan(p.y,p.x+.00001);
		float inner = sqrt(max(0.,1.-r*r));
		float stream = a-14.*t+2.1*inner+.18*sin(a*5.+17.*t+r*5.);
		float thread = pow(.5+.5*cos(18.*stream+2.*sin(11.*r+25.*t)),5.);
		float eddy = .5+.5*sin(4.*stream+1.5*sin(10.*r-23.*t));
		float rim = stroke(r-.949,.057);
		float core = 1.-smoothstep(.07,.62,r);
		c = mix(vec3(.005,.6,.96),vec3(.12,.99,1.),.32*inner+.29*eddy+.28*thread);
		c = mix(c,white,clamp(core+rim+.18*thread*inner+.93*blast,0.,1.));
		float haze = .55*exp(-4.2*max(r-1.,0.));
		float body = max(1.-smoothstep(.92,1.03,r),haze);
		float curl = stroke(r-1.13-.22*sin(a*3.+17.*t),.065)*smoothstep(-.14,.83,sin(a*3.+19.*t));
		float light = curl*(1.-smoothstep(.30,.38,p.y));
		// Broad white wind sheeting off the ball. Its tip stays on the rim.
		for(int i=0;i<5;i++){
			float k = float(i);
			float d = -p.x;
			float h = (k-2.)*(k<2.?.38:.48);
			float y = p.y+h*(size+.21*d)+.028*sin(10.*d+t*27.+k*2.);
			float reach = .36+.4*seed(k+4.)+.14*sin(25.*t+k);
			reach *= 1.-.35*press;
			// Short streams can end before .18. Always taper inside their length.
			float edge = smoothstep(.3*size,size,d)*(1.-smoothstep(.45*reach,reach,d));
			edge *= 1.-smoothstep(.26,.39,p.y);
			// Once the palm is planted, keep the sleeve and face readable.
			edge *= 1.-press*smoothstep(.7*size,1.26*size,d);
			// A leading ball trails across the carrier. Split the upper
			// gusts around the face and route the lower streaks past the hip.
			if(paired) edge *= 1.-.94*smoothstep(.08,.22,d)*(1.-smoothstep(.43,.6,d))*(1.-smoothstep(-.04,.07,p.y));
			float width = .011+.023*press*seed(k+2.);
			light = max(light,edge*(stroke(y,width)+.28*stroke(y,width*4.))*(.84*dash+press));
		}
		c = mix(c,white,clamp(light,0.,1.));
		alpha = max(body,light)*smoothstep(1.,9.,f)*(1.-smoothstep(72.,78.,f));
		if(press>0.){
			// Bent compression fronts sweep back from the contact surface.
			float front = p.x+1.8*p.y*p.y;
			float sweep = fract(t*3.75+.2);
			float band = stroke(front-size+.71*sweep,.018+.022*surge);
			float rim_light = stroke(r-1.08-.54*(1.-surge),.09)*surge;
			float taper = (1.-smoothstep(.17,.36,p.y))*(1.-smoothstep(.29,.54,-p.y));
			float flow = (band*sin(3.14159*sweep)+rim_light)*taper*press*smoothstep(.86,1.07,r);
			// Two advancing crests split above and below the point of pressure.
			// Keep their centres open so the recoil silhouette remains legible.
			for(int i=0;i<2;i++){
				float u = fract(t*2.36+.5*float(i));
				float spread = size+.39*u;
				float arc = length(vec2(p.x+.035,p.y*.85))-spread;
				float flank = smoothstep(.01,.18,p.x)*(1.-smoothstep(.21,.43,p.y));
				float split = smoothstep(.035,.13,abs(p.y))*(1.-smoothstep(.22,.48,-p.y));
				float crest = stroke(arc,.013+.019*surge)+.27*stroke(arc+.025,.046);
				flow += crest*flank*split*press*sin(3.14159*u)*(.55+.35*surge);
			}
			c = mix(c,white,clamp(flow+.26*surge*inner,0.,1.));
			alpha = max(alpha,.84*flow);
		}
		if(gather>0.){
			float d = length(p);
			float swirl = a*3.+d*21.+t*18.+sin(a*2.-t*5.);
			float strands = pow(max(0.,cos(swirl)),12.)+.27*pow(max(0.,cos(2.*swirl)),4.);
			float mist = smoothstep(size*.8,size*1.3,d)*(1.-smoothstep(.09,.51-.024*f,d));
			c = mix(c,ice,mist);
			alpha = max(alpha,gather*mist*strands*.85);
		}
		if(f>=67.){
			float d = length(p);
			float shock = stroke(d-.24-1.44*age,.066)*(1.-smoothstep(.11,.48,age));
			float flare = max(0.,1.-d*.98)*blast*(1.41+.18*cos(9.*a+5.*d)+.13*cos(14.*a-11.*d));
			float edge = d+.063*sin(7.*a+age*19.)+.032*sin(13.*a-15.*d);
			float ember = (1.-smoothstep(.19,.41,age))*(1.-smoothstep(.12,.52,edge));
			float wave = max(ember,max(flare,shock*(.61+.39*sin(6.*a+age*24.))));
			vec3 wind = mix(white,vec3(1.,.83,.51),smoothstep(.06,.23,age));
			c = mix(c,mix(wind,white,ember),clamp(wave*2.,0.,1.));
			alpha = max(alpha,wave);
			// Cinders arc out from the impact, alternating warm facets and dark stone.
			for(int i=1;i<=17;i++){
				float k = float(i);
				float phi = 6.28*seed(k);
				vec2 v = vec2(cos(phi),sin(phi)-.39);
				vec2 q = p-v*(.13+age*(.63+1.12*seed(k+32.)))-vec2(0.,1.75*age*age);
				float spin = phi+age*(4.+k);
				vec2 axis = vec2(cos(spin),sin(spin));
				float chip = abs(dot(q,axis))+.52*abs(dot(q,vec2(axis.y,-axis.x)));
				float dust = stroke(chip,.018+.031*seed(k+6.))*smoothstep(.026,.108,age)*(1.-smoothstep(.31,.59,age));
				c = mix(c,mix(vec3(.15,.115,.093),vec3(1.,.82,.44),step(.51,seed(k+13.))),dust);
				alpha = max(alpha,dust);
			}
		}
		// The pressure wave peels away below the hand after the main explosion.
		float bend = p.y-.24-.11*sin(3.4*p.x+age*6.)-.052*cos(6.*p.x-age*9.);
		float breeze = (stroke(bend,.028)+.56*stroke(bend-.048,.011))*smoothstep(-.65,-.18,p.x);
		breeze *= smoothstep(.13,.29,age)*(1.-smoothstep(.43,.59,age));
		c = mix(c,white,breeze);
		alpha = max(alpha,breeze);
		// A clone carries the same-sized flash closer to the floor.
		// Fade by world height, including the trailing arc, before depth clipping.
		alpha *= smoothstep(.035,.305,height_above_floor);
	}
	ALBEDO = c;
	ALPHA = clamp(alpha,0.,1.)*(1.-smoothstep(.88,.998,max(abs(p.x),abs(p.y))));
}
