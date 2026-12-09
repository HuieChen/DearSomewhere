shader_type canvas_item;
render_mode unshaded;
#include "res://scripts/ui/paper_fibre.gdshaderinc"

uniform vec2 marking;
uniform float clarity = 0.0;
varying vec2 page_position;
varying vec4 tint;

void vertex() {
    page_position = VERTEX;
    tint = COLOR;
}

void fragment() {
    #include "res://scripts/campaign/stationery_sample.gdshaderinc"
    vec4 centre = sampled_paper;
    vec2 texel = TEXTURE_PIXEL_SIZE * 1.35;
    vec4 a = texture(TEXTURE, UV + vec2(texel.x,0.0));
    vec4 b = texture(TEXTURE, UV - vec2(texel.x,0.0));
    vec4 c = texture(TEXTURE, UV + vec2(0.0,texel.y));
    vec4 d = texture(TEXTURE, UV - vec2(0.0,texel.y));
    vec3 dye = (a.rgb*a.a + b.rgb*b.a + c.rgb*c.a + d.rgb*d.a + centre.rgb*centre.a*2.0)
        / max(a.a+b.a+c.a+d.a+centre.a*2.0,0.001);
    float around_ink = 1.0 - smoothstep(53.0,116.0,distance(page_position,marking));
    vec3 ink = mix(centre.rgb,dye,around_ink*(1.0-clarity)*0.65);
    COLOR = vec4(paper_fibres(ink, UV),centre.a)*tint;
}

