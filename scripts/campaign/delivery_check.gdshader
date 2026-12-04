shader_type canvas_item;
render_mode unshaded;
// Render the user's original white tick as the game's teal ink. The gold
// backdrop is outside the tick, not a new painted/re-encoded source image.
void fragment() {
    vec4 source=texture(TEXTURE,UV);
    float ink=smoothstep(0.82,0.96,min(source.r,min(source.g,source.b)));
    COLOR=vec4(vec3(0.32,0.49,0.43),source.a*ink)*COLOR;
}
