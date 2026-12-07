shader_type canvas_item;
varying vec4 paper_tint;
uniform vec4 paper_stock : source_color = vec4(0.0);
void vertex() { paper_tint = COLOR; }
void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    // Lift the paper colour while leaving the darker wax seal and the alpha edge in place.
    float stock_weight = paper_stock.a * smoothstep(0.16, 0.40, sampled_paper.g);
    COLOR = vec4(mix(sampled_paper.rgb, paper_stock.rgb, stock_weight), sampled_paper.a) * paper_tint;
}
