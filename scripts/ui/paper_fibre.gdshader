shader_type canvas_item;
#include "res://scripts/ui/paper_fibre.gdshaderinc"
varying vec4 tint;
varying vec2 paper_position;
void vertex() {
    tint = COLOR;
    paper_position = VERTEX;
}
void fragment() {
    vec4 stock = texture(TEXTURE, UV);
    COLOR = vec4(paper_fibres(stock.rgb, paper_position / vec2(560.0, 480.0)), stock.a) * tint;
}
