shader_type canvas_item;
render_mode unshaded;

// The supplied JPEG is opaque. Clear its neutral white surround at render time,
// leaving the warm paper-coloured bone and the original pencil marks in place.
void fragment() {
    float lightest_edge = min(COLOR.r, min(COLOR.g, COLOR.b));
    COLOR.a *= 1.0 - smoothstep(0.88, 0.99, lightest_edge);
}
