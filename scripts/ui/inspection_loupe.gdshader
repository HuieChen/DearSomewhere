shader_type canvas_item;
render_mode unshaded;

uniform sampler2D desk : hint_screen_texture, repeat_disable, filter_linear;

// Derive the aperture's screen dimensions from its actual rendered quad.
// This also follows stretch, window scale and the paper's entrance animation.
void fragment() {
    vec2 offset = UV - vec2(0.5);
    vec2 screen_span = vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x),
                            dFdy(SCREEN_UV.y) / dFdy(UV.y));
    vec2 sample_at = SCREEN_UV - offset * screen_span * (1.0 - 1.0 / 2.2);
    COLOR = vec4(textureLod(desk, sample_at, 0.0).rgb, 1.0 - step(0.5, length(offset)));
}
