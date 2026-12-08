shader_type canvas_item;
render_mode unshaded;

uniform sampler2D desk : hint_screen_texture, repeat_disable, filter_linear;

varying vec4 canvas_tint;

void vertex() {
    canvas_tint = COLOR;
}

void fragment() {
    vec2 offset = UV - vec2(0.5);
    mat2 uv_gradient = mat2(dFdx(UV), dFdy(UV));
    mat2 screen_gradient = mat2(dFdx(SCREEN_UV), dFdy(SCREEN_UV));
    vec2 screen_offset = screen_gradient * inverse(uv_gradient) * offset;
    vec2 sample_at = SCREEN_UV - screen_offset * (1.0 - 1.0 / 2.2);
    float radius = length(offset);
    float half_pixel = max(0.00001, fwidth(radius) * 0.5);
    float coverage = 1.0 - smoothstep(0.5 - half_pixel, 0.5 + half_pixel, radius);
    COLOR = vec4(textureLod(desk, sample_at, 0.0).rgb, coverage) * canvas_tint;
}
