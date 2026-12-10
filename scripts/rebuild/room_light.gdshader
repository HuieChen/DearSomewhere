shader_type canvas_item;
render_mode unshaded;

// Masks follow the painted fixtures and panes in the source textures.
uniform vec4 pane_a;
uniform vec4 pane_b;
uniform vec4 pane_c;
uniform vec4 bulb_a;
uniform vec4 bulb_b;
uniform vec4 star_fixture;
uniform vec4 room_tint : source_color = vec4(1.0);
uniform vec4 sky_tint : source_color = vec4(1.0);
uniform float lamps : hint_range(0, 1);
uniform float painted_bulb : hint_range(0, 1);

float pane(vec2 p, vec4 bounds) {
    vec2 edge = min(p-bounds.xy, bounds.zw-p);
    return smoothstep(0.0, 0.004, min(edge.x,edge.y));
}
float ellipse(vec2 p, vec4 bulb, float spread) {
    vec2 radius = max(bulb.zw*spread,vec2(0.0001));
    return 1.0-smoothstep(0.65,1.0,length((p-bulb.xy)/radius));
}
void fragment() {
    vec3 ink = COLOR.rgb;
    float glass = max(pane(UV,pane_c),max(pane(UV,pane_a),pane(UV,pane_b)));
    float source = max(ellipse(UV,bulb_a,1.0),ellipse(UV,bulb_b,1.0));
    float pool = max(ellipse(UV,bulb_a,5.5),ellipse(UV,bulb_b,5.5));
    vec3 lit = mix(ink*room_tint.rgb,ink*sky_tint.rgb,glass);
    // Reuse the star's painted silhouette. Its saturated yellow pigment
    // separates the blades from the beige wall and the mirror below.
    float star_area = pane(UV,star_fixture);
    float yellow_paint = smoothstep(0.32,0.53,ink.g-ink.b) *
                         smoothstep(0.67,0.83,ink.r);
    float star = star_area * yellow_paint;
    // The author painted a pale bulb. Leave its glass visible in daylight.
    lit *= 1.0-painted_bulb*source*(1.0-lamps)*0.22;
    lit = mix(lit,ink*vec3(1.05,0.88,0.66),lamps*pool*(1.0-glass)*0.58);
    lit += lamps*source*vec3(0.28,0.19,0.065);
    lit = mix(lit, min(ink*vec3(1.08,1.08,1.08)+vec3(.04,.036,.008),vec3(1.0)),star*lamps);
    COLOR.rgb = min(lit,vec3(1.0));
}
