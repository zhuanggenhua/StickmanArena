shader_type canvas_item;
// 05_03 gi atlas only. Fit the painted skirt edge below the sash and
// suppress the added inner stroke on the open shoulder of sleeve 14.
// The source doctor sheet and its alpha silhouette stay untouched.
void fragment() {
    vec2 p = UV * 1024.0;
    if (TEXTURE_PIXEL_SIZE.x == 1.0/1024.0 && p.x<250.0) {
        if (p.y>611.0 && p.y<754.0) {
            // Keep the sash in place. Taper the former coat into a short gi hem.
            float drop = p.y - 611.0;
            p.x = 149.0 + (p.x - 149.0) * (1.0 + 0.22 * smoothstep(0.0,34.0,drop));
            p.y = min(708.0,611.0+drop*2.1);
            COLOR=texture(TEXTURE,p/1024.0);
        }
        if (p.y>200.0 && p.y<263.0 && p.x>104.0 && p.x<130.0) {
            COLOR.rgb=vec3(1.0,.467,.106);
        }
    }
}
