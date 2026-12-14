shader_type canvas_item;
render_mode unshaded;

uniform sampler2D street_a : source_color, filter_linear, repeat_disable;
uniform sampler2D street_b : source_color, filter_linear, repeat_disable;
uniform float light_mix;
uniform vec2 sun;

// Read the same two registered paintings and the same mix as the road.
vec3 street_paint(vec2 pixel) {
    vec2 uv = (pixel + 0.5) / vec2(textureSize(street_a, 0));
    return mix(textureLod(street_a, uv, 0.0).rgb, textureLod(street_b, uv, 0.0).rgb, light_mix);
}

void fragment() {
    vec2 p = UV / TEXTURE_PIXEL_SIZE;
    // The sprite is 25% taller. Keep the artwork above row 780 at its
    // original proportions and put the extra length into the bare shaft.
    vec2 ink = p;
    ink.y = min(p.y * 1.25, 780.0 + (p.y - 624.0) * (420.0 / 576.0));
    vec4 paint = texture(TEXTURE, ink * TEXTURE_PIXEL_SIZE, 0.55);
    vec3 wood = street_paint(vec2(7740.0, 492.0)); // neighbouring stump
    vec3 cream = street_paint(vec2(8112.0, 277.0)); // canvas awning
    float value = dot(paint.rgb, vec3(0.30, 0.59, 0.11));
    vec3 paper = mix(wood, cream, smoothstep(0.36, 0.94, value));
    vec3 face = mix(paint.rgb * cream / vec3(0.99, 0.90, 0.78), paper, 0.29);
    vec3 pole = wood + (value - 0.395) * cream;
    float shaft = smoothstep(722.0, 745.0, ink.y);
    vec3 lit = mix(face, pole, shaft);

    // A low sun rakes across the board. Its bottom lip shelters the post.
    float side = (p.x - 611.0) / mix(535.0, 70.0, shaft);
    float shade = smoothstep(-0.38, 0.68, sun.x * side + (ink.y - 435.0) * 0.001);
    lit *= 0.97 + sun.y * (0.035 - 0.11 * shade);
    lit *= 1.0 - 0.20 * shaft * (1.0 - smoothstep(748.0, 840.0, ink.y));

    // Keep the contact edge in the grass, including when the sun sets.
    vec2 ground = (p - vec2(611.0, 1200.0)) * vec2(0.088, 0.11);
    float contact = 1.0 - smoothstep(0.35, 1.0, length(ground / vec2(10.0, 2.6)));
    vec2 cast = ground - vec2(18.0 * sun.x, -2.3);
    float spread = 13.0 + 17.0 * abs(sun.x);
    float shadow = 1.0 - smoothstep(0.52, 1.0, length(cast / vec2(spread, 3.9)));
    float darkness = max(0.34 * contact, 0.21 * sun.y * shadow);
    lit *= 1.0 - 0.27 * smoothstep(-9.0, 0.0, ground.y);
    float a = paint.a * (1.0 - smoothstep(-1.5, 0.1, ground.y));
    float opacity = a + darkness * (1.0 - a);
    COLOR = vec4(mix(wood * 0.38, lit, a / max(opacity, 0.0001)), opacity);
}
