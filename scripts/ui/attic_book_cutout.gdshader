shader_type canvas_item;
render_mode unshaded;
uniform vec4 atlas_rect = vec4(0.0,0.0,1.0,1.0);
// Clip the original painted book out of the room atlas, leaving its drawing
// unchanged and the photographed paper visible around its sloping silhouette.
float side(vec2 p, vec2 a, vec2 b) {
    vec2 d=b-a;
    return (d.x*(p.y-a.y)-d.y*(p.x-a.x))/length(d);
}
void fragment() {
    vec2 p=(UV-atlas_rect.xy)/atlas_rect.zw;
    float inside=min(side(p,vec2(.018,.744),vec2(.408,.043)),
        side(p,vec2(.408,.043),vec2(.964,.128)));
    inside=min(inside,side(p,vec2(.964,.128),vec2(.989,.286)));
    inside=min(inside,side(p,vec2(.989,.286),vec2(.682,.923)));
    inside=min(inside,side(p,vec2(.682,.923),vec2(.016,.803)));
    inside=min(inside,side(p,vec2(.016,.803),vec2(.018,.744)));
    COLOR.a*=smoothstep(-.001,.002,inside);
}
