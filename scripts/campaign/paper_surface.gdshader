shader_type canvas_item;

uniform vec4 sheet_bounds;
uniform bool torn_address = false;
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
    if (torn_address) {
        // Landscape slips are drawn on stock rotated a quarter turn to the left.
        // Measure from the visible bottom, independent of the atlas crop and zoom.
        float h = sheet_pos.x / sheet_bounds.z;
        float rim = (0.59 + 1.18 * h) * sheet_bounds.w - sheet_pos.y;
        float v = sheet_pos.x;
        rim += 3.1 * sin(v * 0.28) + 1.4 * sin(v * 0.77) + 0.9 * sin(v * 1.57);
        float aa = max(fwidth(rim) * 0.55, 0.65);
        feather *= smoothstep(-aa, aa, rim);
        paper = mix(vec3(1.0,0.99,0.92), paper, smoothstep(0.0, 3.4, rim));
    }
    COLOR = vec4(paper, mix(stock.a, neighbours.a, 0.28) * feather) * ink_tint;
}
