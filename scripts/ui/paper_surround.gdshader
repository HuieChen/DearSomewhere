shader_type canvas_item;
render_mode unshaded;

// Let the desk show through near the object, with a little more shade at its edges.
void fragment() {
    float distance_from_paper = length((UV - vec2(0.5, 0.54)) * vec2(1.0, 0.84));
    COLOR.a *= mix(0.71, 1.13, smoothstep(0.12, 0.64, distance_from_paper));
}
