shader_type canvas_item;
#include "res://scripts/campaign/stationery_sample.gdshaderinc"
varying vec4 paper_tint;
void vertex() { paper_tint = COLOR; }

void fragment() {
    // An opaque scan has a white matte around the grey foliage.
    vec4 tex = read_stationery(TEXTURE, UV, TEXTURE_PIXEL_SIZE);
    float paper_white = min(tex.r, min(tex.g, tex.b));
    tex.a *= 1.0 - smoothstep(0.915, 0.982, paper_white);
    COLOR = tex * paper_tint;
}
