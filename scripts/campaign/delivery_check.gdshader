shader_type canvas_item;
render_mode unshaded;
// Retain the supplied brush contour and add a small bleed around its edge.
float tick_alpha(vec4 source) {
    return source.a * smoothstep(0.82, 0.96, min(source.r, min(source.g, source.b)));
}

void fragment() {
    vec2 spread = TEXTURE_PIXEL_SIZE * 7.0;
    float ink = tick_alpha(texture(TEXTURE, UV));
    ink = max(ink, tick_alpha(texture(TEXTURE, UV + vec2(spread.x, 0.0))));
    ink = max(ink, tick_alpha(texture(TEXTURE, UV - vec2(spread.x, 0.0))));
    ink = max(ink, tick_alpha(texture(TEXTURE, UV + vec2(0.0, spread.y))));
    ink = max(ink, tick_alpha(texture(TEXTURE, UV - vec2(0.0, spread.y))));
    COLOR = vec4(vec3(0.27, 0.43, 0.38), ink) * COLOR;
}
