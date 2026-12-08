shader_type sky;
// The photographic sky is at infinity. Dust between us and the target
// is integrated in a separate, finite volume and can pass the observer.
uniform sampler2D star_map : source_color, filter_linear_mipmap, repeat_enable;
void sky() {
    vec3 stars = texture(star_map, SKY_COORDS).rgb;
    COLOR = stars * 0.73 + vec3(0.009, 0.015, 0.0405);
}
