shader_type canvas_item;
render_mode unshaded;
varying vec4 scene_tint;
void vertex() { scene_tint = COLOR; }
void fragment() {
    vec4 ink = texture(TEXTURE, UV);
    float rim = smoothstep(.80, .97, min(ink.r, min(ink.g, ink.b)));
    vec3 metal = mix(vec3(.41,.54,.59), vec3(.17,.25,.36), smoothstep(.04,.78,UV.y));
    vec3 paint = mix(ink.rgb*vec3(.68,.74,.87), metal, rim);
    vec2 at = (UV-vec2(.494,.626))*vec2(3.8,4.45);
    float chamber = 1.0-smoothstep(.44,.95,length(at));
    vec3 violet = vec3(.32,.18,.52) + vec3(.26,.30,.32) * (1.0-smoothstep(.07,.65,length(at)));
    float flame = length((UV-vec2(.494,.638))*vec2(8.4,5.8));
    float core = 1.0-smoothstep(.16,.69,flame);
    vec3 light = mix(paint*scene_tint.rgb,vec3(.66,.46,1.0),chamber*.81);
    light += chamber*violet*.32 + vec3(.38,.50,.41)*core;
    COLOR = vec4(light,ink.a*scene_tint.a);
}
