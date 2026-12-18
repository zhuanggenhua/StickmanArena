shader_type canvas_item;
// Same 05_03 atlas regions and colour boundaries as the ninja05 material.
void fragment() {
	vec2 p = UV * 1024.0;
	vec3 orange = vec3(1.0, .412, .064);
	vec3 navy = vec3(.155, .18, .29);
	if (TEXTURE_PIXEL_SIZE.x == 1.0/1024.0 && p.x < 250.) {
		if (p.y > 400.) {
			float hem = 675. - .0017*(p.x-142.)*(p.x-142.);
			if (p.y > hem) discard;
			float seam = 162.+.058*(p.y-489.);
			vec3 fabric = mix(orange,navy,1.-smoothstep(489.,494.,p.y-.42*abs(p.x-seam)));
			if (p.y>hem-25.) fabric=navy;
			if (p.y>hem-9.) fabric=vec3(.04);
			if (p.y<488. && abs(p.x-159.)<.75*(490.-p.y)+4.) fabric=orange;
			COLOR.rgb *= fabric;
			if (abs(p.x-seam)<3. && p.y>488. && p.y<hem-10.) COLOR.rgb=vec3(.83,.84,.85);
		} else {
			float edge=p.y>190. ? p.y-.61*p.x-219. : p.y+.65*p.x-158.;
			COLOR.rgb *= edge > 0. ? navy * 0.82 : navy;
		}
	}
}
