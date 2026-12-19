shader_type canvas_item;
render_mode unshaded;

uniform float remaining = 1.0;
uniform sampler2D trail : filter_linear, repeat_disable;
uniform bool ink = false;
varying vec2 paper;

// Font UVs are atlas coordinates. VERTEX keeps a single stroke continuous
// over spaces and across glyphs in both languages.
void vertex() {
    paper = VERTEX + (ink ? vec2(150.0, 143.0) : vec2(0.0));
}

float grain(vec2 point) {
    return fract(sin(dot(point, vec2(41.31, 157.47))) * 3758.674);
}

float noise_field(vec2 point) {
    vec2 base = floor(point);
    vec2 part = fract(point);
    vec2 blend = part * part * (3.0 - 2.0 * part);
    return mix(mix(grain(base), grain(base + vec2(1, 0)), blend.x),
               mix(grain(base + vec2(0, 1)), grain(base + vec2(1, 1)), blend.x), blend.y);
}

void fragment() {
    vec2 at = (paper - vec2(120.0, 127.0)) / vec2(384.0, 96.0);
    float veil = texture(trail, at).r * remaining;
    if (ink) {
        COLOR.a *= 1.0 - smoothstep(0.03, 1.0, veil);
    } else {
        float cloud = noise_field(paper * 0.082);
        float fibres = noise_field(paper * vec2(0.37, 0.66));
        float spread = 0.0;
        for (int i = 0; i < 7; i++) {
            float n = float(i);
            vec2 centre = vec2(172.0 + n * 47.0, 175.0 + sin(n * 1.9) * 6.0);
            centre.x += 12.0 * sin(n * 2.15);
            centre.y += 5.0 * sin(n * 1.47);
            float edge = length((paper - centre) / vec2(52.0 + 11.0 * sin(n), 25.0 + 7.0 * cos(n * 2.1)));
            spread = max(spread, 1.0 - smoothstep(0.18, 1.0, edge + cloud * 0.26));
        }
        vec3 powder = mix(vec3(0.43, 0.35, 0.29), vec3(0.60, 0.51, 0.41), cloud);
        float opacity = spread * (0.17 + cloud * 0.22 + fibres * 0.12);
        COLOR = vec4(powder, opacity * COLOR.a * veil);
    }
}
