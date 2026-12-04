shader_type canvas_item;
render_mode unshaded;

// Sample the raised pads on the authored wax seal as ink on a receipt.
uniform vec4 ink : source_color = vec4(0.54, 0.28, 0.24, 0.90);
varying vec4 tint;

void vertex() {
    tint = COLOR;
}

void fragment() {
    float pad = texture(TEXTURE, vec2(390.0 / 900.0, 480.0 / 775.0)).r;
    float wax = texture(TEXTURE, vec2(390.0 / 900.0, 330.0 / 775.0)).r;
    float relief = (wax - texture(TEXTURE, UV).r) / max(wax - pad, 0.001);
    COLOR = vec4(ink.rgb, ink.a * smoothstep(0.35, 0.93, relief)) * tint;
}

