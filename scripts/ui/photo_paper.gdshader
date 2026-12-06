shader_type canvas_item;
render_mode unshaded;
uniform float age : hint_range(0.0,1.0) = 0.0;
uniform bool reverse = false;
varying vec4 canvas_tint;
void vertex() { canvas_tint = COLOR; }
float grain(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
void fragment() {
    vec4 source = texture(TEXTURE, UV);
    // All authored pictures include white margins. Limit paper treatment to
    // the outer 5 percent: never mistake pale hair or a dress for the frame.
    float edge = min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
    float border = 1.0-smoothstep(0.035,0.055,edge);
    float wear = (1.0-smoothstep(0.0,0.018,edge))*age;
    float noise = grain(floor(UV/TEXTURE_PIXEL_SIZE));
    vec3 paper = mix(vec3(0.99,0.978,0.948),vec3(0.90,0.846,0.718),age);
    vec3 ink = source.rgb;
    float luma = dot(ink,vec3(.299,.587,.114));
    // Emulsion fade and warm paper affect the WHOLE print, including the
    // image. Older prints lose some saturation and deep black; recent ones
    // retain their colour. UVs/aspect and the supplied drawing stay untouched.
    ink = mix(ink,vec3(luma),age*.34);
    ink *= mix(vec3(1.0),vec3(1.035,.99,.87),age*.65);
    ink = mix(ink,paper,age*.115);
    vec3 treated = mix(ink,ink*paper,border*.48);
    if (reverse) treated = paper;
    treated -= vec3(wear*(.025+noise*.028));
    treated += vec3((noise-.5)*.026*age);
    // Sub-pixel softening at the paper edge, never an outline or dark stain.
    float alpha = smoothstep(0.0,0.0008,edge);
    COLOR = vec4(treated,source.a*alpha)*canvas_tint;
}
