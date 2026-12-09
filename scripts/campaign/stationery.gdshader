shader_type canvas_item;
varying vec4 paper_tint;
uniform vec4 paper_stock : source_color = vec4(0.0);
uniform vec4 paper_dye : source_color = vec4(0.0);
uniform vec4 wax_dye : source_color = vec4(0.0);
void vertex() { paper_tint = COLOR; }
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
    COLOR = vec4(ink, sampled_paper.a) * paper_tint;
}
