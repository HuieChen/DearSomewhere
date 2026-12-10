shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform float veil = 1.0;
void vertex() {
    POSITION=vec4(VERTEX.xy,1.0,1.0);
}
void fragment(){
    vec4 light=texture(clouds,SCREEN_UV);
    ALBEDO=light.rgb;
    ALPHA=light.a*veil;
}
