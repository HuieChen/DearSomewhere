shader_type canvas_item;
varying vec4 paper_tint;
void vertex() { paper_tint = COLOR; }
void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    COLOR = sampled_paper * paper_tint;
}
