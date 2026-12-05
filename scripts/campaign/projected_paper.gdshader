shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
varying vec4 layer_color;
void vertex() { layer_color = COLOR; }
void fragment() {
    // Transparent viewports store premultiplied colour. Sample a screen pixel's
    // footprint on the tilted paper, including the transparent margin outside it.
    vec2 dx = dFdx(UV);
    vec2 dy = dFdy(UV);
    vec4 sum = vec4(0.0);
    for (int y = 0; y < 4; y++) {
        for (int x = 0; x < 4; x++) {
            vec2 offset = ((float(x) - 1.5) * dx + (float(y) - 1.5) * dy) * 0.25;
            sum += texture(TEXTURE, UV + offset);
        }
    }
    COLOR = (sum / 16.0) * vec4(layer_color.rgb * layer_color.a, layer_color.a);
}
