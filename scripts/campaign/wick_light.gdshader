shader_type canvas_item;
render_mode unshaded, blend_add;

void fragment() {
    vec2 p = (UV-.5)*2.;
    float falloff = max(0.,1.-length(p*vec2(1.,1.14)));
    float flame = .965+.025*sin(TIME*4.3)+.01*sin(TIME*8.2);
    COLOR = vec4(vec3(.48,.32,.92), COLOR.a*falloff*falloff*(.37+.49*pow(falloff,5.))*flame);
}
