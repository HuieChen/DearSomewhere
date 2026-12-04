shader_type canvas_item;

void fragment() {
    // An opaque scan has a white matte around the grey foliage.
    float paper_white = min(COLOR.r, min(COLOR.g, COLOR.b));
    COLOR.a *= 1.0 - smoothstep(0.915, 0.982, paper_white);
}
