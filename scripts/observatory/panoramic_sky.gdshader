shader_type sky;
// Continuous spherical surround; the scientific source remains the NASA star map.
// The low-frequency cloud colour is original atmospheric staging, not survey data.
uniform sampler2D star_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D nebula_image : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 cloud_origin = vec3(0.);
float field(vec3 p) {
    return sin(p.x + sin(p.y * 1.17)) * cos(p.y * .91 + sin(p.z))
        + sin(p.z * 1.31 + cos(p.x * .8)) * .55;
}
void sky() {
    vec3 d = normalize(EYEDIR);
    // The surrounding clouds have finite depth. Distant stars stay on the celestial sphere.
    float along = dot(cloud_origin, d);
    float reach = sqrt(1. - dot(cloud_origin, cloud_origin) + along * along) - along;
    d = normalize(cloud_origin + d * reach);
    float wide = field(d * 3.1 + vec3(2.4, 1.2, -.6));
    float fine = field(d * 10.7 + vec3(5., -2., 3.)) * .18;
    float mist = smoothstep(-1.2, 1.25, wide + fine);
    float ribbon = smoothstep(.1, .95, mist);
    vec3 cool = vec3(.012, .025, .048);
    vec3 warm = vec3(.063, .029, .055);
    vec3 clouds = mix(cool, warm, .5 + .5 * sin(d.x * 3. + d.z * 2.));
    // Smooth direction projections extend this photo continuously at seams and poles.
    vec3 weights=pow(abs(d),vec3(4.));weights/=max(dot(weights,vec3(1.)),.0001);
    vec2 warp=vec2(sin(wide*1.1),cos(wide*.9))*.07;
    vec3 a=texture(nebula_image,clamp(d.yz*.42+.5+warp,vec2(.03),vec2(.97))).rgb;
    vec3 b=texture(nebula_image,clamp(d.zx*.42+.5+warp,vec2(.03),vec2(.97))).rgb;
    vec3 c=texture(nebula_image,clamp(d.xy*.42+.5+warp,vec2(.03),vec2(.97))).rgb;
    vec3 surround=a*weights.x+b*weights.y+c*weights.z;
    vec3 stars=texture(star_map,SKY_COORDS).rgb;
    COLOR=surround*(.38+.26*mist)+stars*.36+vec3(.003,.004,.008)+clouds*(.1+ribbon*.3);
}
