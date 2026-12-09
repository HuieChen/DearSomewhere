shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 route_axis;
uniform float period;
varying float eye_distance;
void vertex() {
    vec3 center=MODEL_MATRIX[3].xyz;
    float along=dot(CAMERA_POSITION_WORLD-center,route_axis);
    center+=route_axis*period*floor(along/period+.5);
    vec4 center_view=VIEW_MATRIX*vec4(center,1.0);
    eye_distance=length(center_view.xyz);
    float span=length(MODEL_MATRIX[0].xyz);
    // Carry subpixel stars smoothly down to the far bank.
    span=max(span,eye_distance*.0009);
    POSITION=PROJECTION_MATRIX*(center_view+vec4(VERTEX.xy*span,0.0,0.0));
}
void fragment() {
    float r=length(UV-.5)*2.0;
    float core=exp(-12.0*r*r)+.19*exp(-4.0*r*r);
    ALBEDO=COLOR.rgb;
    ALPHA=COLOR.a*core*(1.0-smoothstep(165.0,235.0,eye_distance))*(1.0-smoothstep(.7,1.0,r))*smoothstep(1.,3.,eye_distance);
}
