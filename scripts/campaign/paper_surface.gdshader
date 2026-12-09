shader_type canvas_item;
#include "res://scripts/ui/paper_fibre.gdshaderinc"

uniform vec4 sheet_bounds;
varying vec2 sheet_pos;
varying vec4 ink_tint;

void vertex() {
    sheet_pos = VERTEX - sheet_bounds.xy;
    ink_tint = COLOR;
}

void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    vec4 stock = sampled_paper;
    vec2 px = TEXTURE_PIXEL_SIZE * 0.85;
    vec4 neighbours = (texture(TEXTURE, UV + vec2(px.x, 0.0)) + texture(TEXTURE, UV - vec2(px.x, 0.0))
                      + texture(TEXTURE, UV + vec2(0.0, px.y)) + texture(TEXTURE, UV - vec2(0.0, px.y))) * 0.25;
    vec2 edge = min(sheet_pos, sheet_bounds.zw - sheet_pos);
    float along = edge.x < edge.y ? sheet_pos.y : sheet_pos.x;
    float fibre = 0.7 + 0.42 * sin(along * 0.22 + sin(along * 0.031)) + 0.24 * sin(along * 0.83);
    float feather = smoothstep(0.0, 1.35, min(edge.x, edge.y) - fibre);
    vec3 paper = mix(stock.rgb, neighbours.rgb, 0.26 * neighbours.a);
    COLOR = vec4(paper_fibres(paper, UV), mix(stock.a, neighbours.a, 0.28) * feather) * ink_tint;
}
