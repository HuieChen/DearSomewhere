// Integrate the source ink over the output pixel when a large scan is reduced.
// At native size or above, retain the original bilinear sample.
vec4 read_stationery(sampler2D source, vec2 uv, vec2 texel_size) {
    vec2 dx = dFdx(uv);
    vec2 dy = dFdy(uv);
    float reduction = max(length(dx / texel_size), length(dy / texel_size));
    vec4 centre = texture(source, uv);
    if (reduction <= 1.0) { return centre; }
    vec4 sum = vec4(0.0);
    for (int y = 0; y < 3; y++) {
        for (int x = 0; x < 3; x++) {
            vec2 offset = (float(x - 1) * dx + float(y - 1) * dy) / 3.0;
            vec4 sample_ink = texture(source, uv + offset);
            sum += vec4(sample_ink.rgb * sample_ink.a, sample_ink.a);
        }
    }
    vec4 filtered = vec4(sum.rgb / max(sum.a, 0.00001), sum.a / 9.0);
    return mix(centre, filtered, smoothstep(1.0, 2.0, reduction));
}
