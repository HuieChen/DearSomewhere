shader_type canvas_item;
render_mode unshaded;
// RG8 stores the first contact time and paper coverage separately.
// Red vertex values count letters within just this line fragment.
uniform float written = 0.0;
uniform vec4 ink : source_color = vec4(0.29, 0.235, 0.225, 1.0);
varying float index;
varying float opacity;
void vertex() {
    opacity = COLOR.a;
    index = floor(COLOR.r * 255.0 + 0.5);
}
float mark(sampler2D field, vec2 coord, float t) {
    vec2 nib = texture(field, coord).rg;
    return nib.g * smoothstep(nib.r - 0.012, nib.r + 0.012, t);
}
void fragment() {
    float t = written - index;
    // Integrate coverage at subpixel offsets without averaging together the
    // first and last strokes of a character in a mipmap.
    vec2 a = (dFdx(UV) + dFdy(UV)) * 0.245;
    vec2 b = (dFdx(UV) - dFdy(UV)) * 0.245;
    float coverage = 0.0;
    if (t > 0.0) {
        coverage = 0.25 * (mark(TEXTURE, UV+a, t) + mark(TEXTURE, UV-a, t) + mark(TEXTURE, UV+b, t) + mark(TEXTURE, UV-b, t));
    }
    COLOR = vec4(ink.rgb, coverage * ink.a * opacity);
}
