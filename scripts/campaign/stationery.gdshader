shader_type canvas_item;
#include "res://scripts/campaign/stationery_sample.gdshaderinc"
varying vec4 paper_tint;
void vertex() { paper_tint = COLOR; }
void fragment() { COLOR = read_stationery(TEXTURE, UV, TEXTURE_PIXEL_SIZE) * paper_tint; }
