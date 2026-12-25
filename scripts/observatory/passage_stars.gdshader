shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec3 route_axis;
uniform vec3 exposure_path;
uniform float period;
uniform float block_index;
varying vec2 stamp;
varying float span_ratio;
varying float prominence;
varying float visibility;

void vertex() {
    vec3 center = MODEL_MATRIX[3].xyz;
    float along = dot(CAMERA_POSITION_WORLD - center, route_axis);
    float copy = floor(along / period + .5);
    float cell = block_index + copy;
    vec3 radial = center - route_axis * dot(center, route_axis);
    float twist = cell * 2.399963 + 0.11 * sin(cell * COLOR.r);
    center += route_axis * period * copy + (cos(twist) - 1.) * radial + sin(twist) * cross(route_axis, radial);
    vec3 p = (VIEW_MATRIX * vec4(center, 1.)).xyz;
    float depth = max(-p.z, .2);
    float width = length(MODEL_MATRIX[0].xyz);
    float hero = smoothstep(.25, .36, width);
    float radius = clamp(width / depth, .00165+hero*.005, .006+hero*.015);
    // Project this knot at both ends of the exposure. Turning the scope at
    // rest adds no trail, and looking across the route produces lateral sweep.
    vec3 step_eye = (VIEW_MATRIX * vec4(exposure_path, 0.)).xyz;
    vec2 motion = (step_eye.xy + p.xy * step_eye.z / depth) / max(depth - step_eye.z, .4);
    float speed = length(motion);
    vec2 axis = speed > .00001 ? motion / speed : vec2(1.,0.);
    float tail = min(speed, .037);
    span_ratio = tail / radius;
    vec2 local = vec2(mix(-radius, radius + tail, UV.x), VERTEX.y * 2. * radius);
    stamp = local / radius;
    vec2 offset = mat2(axis, vec2(-axis.y,axis.x)) * local;
    POSITION = PROJECTION_MATRIX * vec4(p + vec3(offset * depth, 0.), 1.);
    prominence = smoothstep(.10, .20, width)*.68+hero*1.55;
    visibility = smoothstep(5., 23., -p.z) * (1. - smoothstep(158., 229., length(p)));
}
void fragment() {
    float x = clamp(stamp.x, 0., span_ratio);
    vec2 d = stamp - vec2(x,0.);
    float r2 = dot(d,d);
    float along = x / max(span_ratio, .001);
    float falloff = (1. - smoothstep(.0,1.,along)) / (1. + .073 * span_ratio);
    float body = exp(-25. * r2) + .27 * exp(-6. * r2);
    float point = exp(-16. * dot(stamp,stamp));
    float glint = exp(-32. * min(abs(stamp.x),abs(stamp.y))) * exp(-3.3 * length(stamp));
    float halo = max(prominence-1.,0.) * exp(-5.8 * r2);
    float glow = body * falloff + .73 * point + prominence * .68 * glint + .27 * halo;
    ALBEDO = COLOR.rgb;
    ALPHA = COLOR.a * visibility * glow * (1. - smoothstep(.64,1.,r2));
}
