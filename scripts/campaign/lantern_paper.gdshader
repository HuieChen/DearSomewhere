shader_type canvas_item;
render_mode unshaded;

// Tint only existing paper. The edge of the illuminated area passes
// continuously over the flap, the old hairs and the seal.
uniform vec2 spot;
uniform vec2 span;
varying vec2 sheet;
varying vec4 tint;
void vertex() {
    sheet = VERTEX;
    tint = COLOR;
}
void fragment() {
    vec4 paper = texture(TEXTURE,UV);
    vec3 shade = paper.rgb * tint.rgb;
    float r = length((sheet-spot)/span);
    float level = 1.0 - smoothstep(.14,1.0,r);
    float warmth = smoothstep(.10,.60,paper.g);
    vec3 violet = mix(shade, shade*vec3(1.16,1.12,1.17)+vec3(.075,.066,.132), .44+warmth*.56);
    COLOR = vec4(mix(shade,violet,level),paper.a*tint.a);
}
