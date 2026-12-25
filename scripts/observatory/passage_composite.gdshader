shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform float veil = 1.0;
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
    ALPHA=light.a * veil;
}
