shader_type canvas_item;
uniform vec4 paper_colour : source_color = vec4(1.0);
varying vec4 tint;
void vertex() {
    tint = COLOR;
}
void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    float brightness = dot(sampled_paper.rgb, vec3(0.299, 0.587, 0.114));
    float red_wax = smoothstep(0.16, 0.38, sampled_paper.r - sampled_paper.g);
    vec3 paper = paper_colour.rgb * (0.58 + 0.48 * brightness);
    COLOR = vec4(mix(paper, sampled_paper.rgb, red_wax), sampled_paper.a) * tint;
}
