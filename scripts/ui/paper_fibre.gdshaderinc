// Relief from the game's ivory paper scan, sampled in sheet coordinates.
uniform sampler2D fibre_mask : source_color, repeat_enable, filter_linear_mipmap;
uniform float fibre_strength = 1.0;
vec3 paper_fibres(vec3 stock, vec2 paper_uv) {
    vec4 fibre = texture(fibre_mask, paper_uv);
    float lightness = dot(stock, vec3(0.299, 0.587, 0.114));
    return mix(stock, fibre.rgb, fibre.a * fibre_strength * smoothstep(0.18, 0.68, lightness));
}
