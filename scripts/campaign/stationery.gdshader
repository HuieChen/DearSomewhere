shader_type canvas_item;
#include "res://scripts/ui/paper_fibre.gdshaderinc"
varying vec4 paper_tint;
uniform vec4 paper_stock : source_color = vec4(0.0);
uniform vec4 paper_dye : source_color = vec4(0.0);
uniform vec4 wax_dye : source_color = vec4(0.0);
uniform float paper_wear = 0.0;
uniform float wear_seed = 0.0;
float grain_at(vec2 cell) {
    return fract(sin(dot(cell + wear_seed, vec2(41.7, 87.3))) * 43758.5453);
}
void vertex() { paper_tint = COLOR; }
void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    // Lift the paper colour while leaving the darker wax seal and the alpha edge in place.
    float stock_weight = paper_stock.a * smoothstep(0.16, 0.40, sampled_paper.g);
    float grain = dot(sampled_paper.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 ink = mix(sampled_paper.rgb, paper_stock.rgb, stock_weight);
    ink = mix(ink, paper_dye.rgb * (0.32 + 0.73 * grain), paper_dye.a);
    if (paper_wear > 0.0) {
        float granules = grain_at(floor(UV * vec2(880.0, 1180.0)));
        float fibers = grain_at(floor((UV + vec2(UV.y * 0.17, 0.0)) * vec2(288.0, 520.0)));
        float wear = smoothstep(0.91, 1.0, fibers) * 0.038 + (granules - 0.45) * 0.031;
        float wax = smoothstep(0.09, 0.23, sampled_paper.r - sampled_paper.g)
            * (1.0 - smoothstep(0.30, 0.59, sampled_paper.g));
        ink -= vec3(wear, wear * 1.1, wear * 1.22) * paper_wear * (1.0 - wax);
        ink = mix(ink, wax_dye.rgb * (0.49 + grain * 1.15), wax * wax_dye.a);
    }
    COLOR = vec4(paper_fibres(ink, UV), sampled_paper.a) * paper_tint;
}
