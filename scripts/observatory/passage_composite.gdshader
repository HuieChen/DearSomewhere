shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform float veil = 1.0;
uniform sampler2D survey: source_color, filter_linear_mipmap, repeat_disable;
uniform mat3 look;
uniform float lens;
uniform float inside;
uniform float bank_phase;
void vertex() {
    POSITION=vec4(VERTEX.xy,1.0,1.0);
}
void fragment(){
    // Resolve the interleaved fog samples before adding the sharp stars.
    vec2 h=.46/vec2(textureSize(clouds,0));
    vec4 light=.25*(texture(clouds,SCREEN_UV+h)+texture(clouds,SCREEN_UV-h)
        +texture(clouds,SCREEN_UV+vec2(h.x,-h.y))+texture(clouds,SCREEN_UV+vec2(-h.x,h.y)));
    vec4 core = texture(clouds, SCREEN_UV);
    light = mix(light,core,.41);
    ALBEDO=light.rgb;
    float opacity = light.a * veil;
    if (inside > .001) {
        // Deep filaments remain angular detail at display resolution. Sample
        // the chart along the sightline, not at the low-resolution fog UV.
        vec2 screen = (SCREEN_UV * 2. - 1.) * vec2(1.777778,-1.);
        vec3 ray = look * normalize(vec3(screen*lens,-1.));
        vec2 chart = .5 + vec2(ray.x,-ray.y)*.51
            + .018*vec2(sin(bank_phase),cos(bank_phase));
        float mask = 1.-smoothstep(.34,.5,max(abs(chart.x-.5),abs(chart.y-.5)));
        vec3 lace = texture(survey,chart,-.35).rgb;
        // Keep fine strands without superimposing the full subject again.
        vec3 detail = max(lace-textureLod(survey,chart,2.4).rgb,vec3(0.));
        float filaments = max(detail.r,max(detail.g,detail.b));
        float density = mask * inside * (.045+.34*smoothstep(.015,.26,filaments)) * (.6+.4*light.a);
        lace = clamp(lace + detail*.8,0.,1.);
        ALBEDO = (light.rgb*opacity + lace*density*(1.-opacity)) / max(.0001,opacity+density*(1.-opacity));
        opacity += (1.-opacity)*density;
    }
    ALPHA=opacity;
}
