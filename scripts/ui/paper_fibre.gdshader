shader_type canvas_item;
#include "res://scripts/ui/paper_fibre.gdshaderinc"
uniform bool use_face_uv = false;
varying vec4 tint;
varying vec2 paper_position;
void vertex() {
    tint = COLOR;
    paper_position = VERTEX;
}
void fragment() {
    vec4 stock = texture(TEXTURE, UV);
    vec3 paper = stock.rgb;
    if (TEXTURE_PIXEL_SIZE.x < 1.0) {
        vec2 grain_uv = use_face_uv ? UV * vec2(2.0, 1.5) : paper_position / vec2(560.0, 480.0);
        paper = paper_fibres(paper, grain_uv);
    }
    COLOR = vec4(paper, stock.a) * tint;
}
