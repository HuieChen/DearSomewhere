shader_type canvas_item;
render_mode unshaded;
// On the street the pale icon rim is the lantern's metal housing. The
// violet window stays luminous, while the outside follows the night tint.
varying vec4 scene_tint;
void vertex() { scene_tint = COLOR; }
void fragment() {
    vec4 ink = texture(TEXTURE, UV);
    float rim = smoothstep(.82, .98, min(ink.r, min(ink.g, ink.b)));
    vec3 metal = mix(vec3(.41,.60,.63), vec3(.19,.34,.38), smoothstep(.04,.78,UV.y));
    float glass = smoothstep(.04,.19,ink.b - ink.g);
    vec3 paint = mix(ink.rgb * vec3(.80,.88,.95), metal, rim);
    paint += vec3(.16,.10,.20)*glass;
    COLOR = vec4(paint, ink.a) * scene_tint;
}