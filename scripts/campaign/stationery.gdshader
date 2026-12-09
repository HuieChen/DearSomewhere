shader_type canvas_item;
varying vec4 paper_tint;
varying vec2 print_position;
uniform vec4 print_trim = vec4(0.0);
uniform vec4 paper_stock : source_color = vec4(0.0);
uniform vec4 paper_dye : source_color = vec4(0.0);
uniform vec4 wax_dye : source_color = vec4(0.0);
void vertex() {
    paper_tint = COLOR;
    print_position = VERTEX;
}
void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    // Lift the paper colour while leaving the darker wax seal and the alpha edge in place.
    float stock_weight = paper_stock.a * smoothstep(0.16, 0.40, sampled_paper.g);
    float grain = dot(sampled_paper.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 ink = mix(sampled_paper.rgb, paper_stock.rgb, stock_weight);
    ink = mix(ink, paper_dye.rgb * (0.32 + 0.73 * grain), paper_dye.a);
    float wax = smoothstep(0.09, 0.23, sampled_paper.r - sampled_paper.g)
        * (1.0 - smoothstep(0.30, 0.59, sampled_paper.g));
    ink = mix(ink, wax_dye.rgb * (0.49 + grain * 1.15), wax * wax_dye.a);
    float coverage = sampled_paper.a;
    if (print_trim.z > 0.0) {
        vec2 face = print_position - print_trim.xy;
        vec2 pixel = max(fwidth(print_position), vec2(0.001));
        vec2 from_edge = min(face, print_trim.zw - face) / pixel;
        coverage *= smoothstep(0.0, 1.0, min(from_edge.x, from_edge.y));
    }
    COLOR = vec4(ink, coverage) * paper_tint;
}
