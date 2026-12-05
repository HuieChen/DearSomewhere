// Integrate the source ink over the output pixel when a large scan is reduced.
// At native size or above, retain the original bilinear sample.
vec4 sampled_paper = texture(TEXTURE, UV);
{
    vec2 dx = dFdx(UV);
    vec2 dy = dFdy(UV);
    float reduction = max(length(dx / TEXTURE_PIXEL_SIZE), length(dy / TEXTURE_PIXEL_SIZE));
    if (reduction > 1.0) {
        vec4 sum = vec4(0.0);
        for (int y = 0; y < 3; y++) {
            for (int x = 0; x < 3; x++) {
                vec2 offset = (float(x - 1) * dx + float(y - 1) * dy) / 3.0;
                vec4 sample_ink = texture(TEXTURE, UV + offset);
                sum += vec4(sample_ink.rgb * sample_ink.a, sample_ink.a);
            }
        }
        vec4 filtered = vec4(sum.rgb / max(sum.a, 0.00001), sum.a / 9.0);
        sampled_paper = mix(sampled_paper, filtered, smoothstep(1.0, 2.0, reduction));
    }
}
