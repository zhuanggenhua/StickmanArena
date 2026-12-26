shader_type canvas_item;
uniform bool back_facing = false;
uniform sampler2D gi_front_atlas : source_color, filter_linear;
// 05_03 gi atlas only. Fit the painted skirt edge below the sash and
// suppress the added inner stroke on the open shoulder of sleeve 14.
// The source doctor sheet and its alpha silhouette stay untouched.
void fragment() {
    vec2 p = UV * 1024.0;
    if (TEXTURE_PIXEL_SIZE.x == 1.0/1024.0 && p.x<250.0) {
        // The back uses its own angle artwork on the original body UVs.
        // Reuse the approved emblem from the front atlas, without a new glyph.
        if (back_facing && p.x > 87.0 && p.x < 203.0 && p.y > 431.0 && p.y < 556.0) {
            vec2 emblem = (p - vec2(145.0, 493.0)) * (23.0 / 30.0);
            if (length(emblem) < 23.0) {
                // The body turns as a whole; keep the written emblem readable.
                COLOR.rgb = texture(gi_front_atlas, (vec2(176.0, 521.0) + vec2(-emblem.x, emblem.y)) / 1024.0).rgb;
            }
        }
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
