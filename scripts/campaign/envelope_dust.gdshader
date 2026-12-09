shader_type canvas_item;
render_mode unshaded;
uniform sampler2D remaining : filter_linear, repeat_disable;
uniform vec2 paper_origin;
varying vec2 paper_point;

void vertex() {
    paper_point = VERTEX + paper_origin;
}

void fragment() {
    float alpha = texture(TEXTURE, UV).a;
    float cover = texture(remaining, paper_point / vec2(780.0, 384.0)).r;
    vec2 cell = floor(paper_point * 1.3);
    float grain = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
    float mottling = sin(paper_point.y * .031 + cos(paper_point.x * .023)) * .035;
    COLOR = vec4(vec3(.66, .65, .64) + (grain - .5) * .07,
                 alpha * cover * (.37 + mottling + (grain - .5) * .13));
}
