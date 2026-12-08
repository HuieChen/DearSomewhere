shader_type canvas_item;
render_mode unshaded;

// The supplied JPEG is opaque. Clear its neutral white surround at render time,
// leaving the warm paper-coloured bone and the original pencil marks in place.
void fragment() {
    // Selection warms the parent CanvasItem. Key the original JPEG so a
    // selected bone keeps its silhouette against the wood of the box.
    vec3 source = texture(TEXTURE, UV).rgb;
    float lightest_edge = min(source.r, min(source.g, source.b));
    COLOR.a *= 1.0 - smoothstep(0.88, 0.99, lightest_edge);
}
