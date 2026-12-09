shader_type canvas_item;
render_mode unshaded;
uniform vec2 strip_in_art;
uniform int part = -1;
uniform bool shadow = false;
varying vec2 p;
void vertex() { p = VERTEX - strip_in_art; }
float fibres(float x, float seed) {
    return sin(x*.125 + seed)*3.1 + sin(x*.49 + seed)*1.85 + sin(x*1.39 + seed)*.8;
}
void fragment() {
    float top = p.y - fibres(p.x, .8);
    float side = p.x - fibres(p.y, 1.6);
    float first = p.x - 94.0 - fibres(p.y, 2.6);
    float second = p.x - 188.0 - fibres(p.y, .3);
    float boundary = min(top, side);
    if (part == -1) { boundary = -boundary; }
    else if (part == 0) { boundary = min(boundary,-first); }
    else if (part == 1) { boundary = min(top,min(first,-second)); }
    else { boundary = min(top,second); }
    float coverage = smoothstep(-.6,.6,boundary);
    float rim = 1.0-smoothstep(.7,2.4,boundary);
    COLOR.rgb = shadow ? vec3(.22,.13,.09) : mix(COLOR.rgb,vec3(.96,.89,.77),rim*.83);
    COLOR.a *= coverage * (shadow ? .24 : 1.0);
}
