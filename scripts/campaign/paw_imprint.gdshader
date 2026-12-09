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
    // Exclude the dark rim of the seal around the outside of the pads.
    vec2 from_center = (UV * vec2(900.0, 775.0) - vec2(400.0, 405.0)) / vec2(250.0, 215.0);
    float inside = 1.0 - smoothstep(0.98, 1.0, length(from_center));
    COLOR = vec4(ink.rgb, ink.a * smoothstep(0.35, 0.93, relief) * inside) * tint;
}

