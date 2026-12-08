shader_type canvas_item;
render_mode unshaded;
varying vec4 ink_tint;

void vertex() {
    ink_tint = COLOR;
}

// The blue channel separates the supplied white tick from the golden stock.
float tick_alpha(vec4 source) {
    return source.a * smoothstep(0.35, 0.86, source.b);
}

void fragment() {
    // Sample within the screen pixel and apply the teal ink after extraction.
    vec2 dx = dFdx(UV) * 0.45;
    vec2 dy = dFdy(UV) * 0.45;
    float ink = tick_alpha(texture(TEXTURE, UV)) * 0.40;
    ink += 0.15 * tick_alpha(texture(TEXTURE, UV + dx + dy));
    ink += 0.15 * tick_alpha(texture(TEXTURE, UV + dx - dy));
    ink += 0.15 * tick_alpha(texture(TEXTURE, UV - dx + dy));
    ink += 0.15 * tick_alpha(texture(TEXTURE, UV - dx - dy));
    COLOR = vec4(vec3(0.27, 0.43, 0.38), ink) * ink_tint;
}
