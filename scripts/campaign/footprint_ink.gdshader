shader_type canvas_item;
uniform vec4 pigment : source_color = vec4(0.47, 0.36, 0.28, 1.0);
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
    vec4 print_sample = texture(TEXTURE, UV);
    float darkness = 1.0 - dot(print_sample.rgb, vec3(0.299, 0.587, 0.114));
    float transfer = smoothstep(0.04, 0.57, darkness);
    COLOR = vec4(pigment.rgb, print_sample.a * transfer * pigment.a) * tint;
}
