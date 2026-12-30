shader_type canvas_item;
render_mode unshaded;
// Pigments on the supplied folding carton. Keep the bent corner, thumb
// notch, paper edges and bag cord in the same place under the loupe.
varying vec4 room;
void vertex() { room=COLOR; }
float star(vec2 p) {
    vec2 q=abs(p)/vec2(.016,.023);
    return 1.0-smoothstep(.88,1.10,sqrt(q.x)+sqrt(q.y));
}
void fragment() {
    vec4 source=texture(TEXTURE,UV);
    vec2 p=vec2(UV.x+.05*(UV.y-.54),UV.y+UV.x*.029);
    vec3 rgb=source.rgb;
    float board = smoothstep(.284,.336,rgb.r)*(1.0-smoothstep(.39,.5,rgb.r));
    vec3 plum=mix(vec3(.277,.24,.374),vec3(.349,.298,.44),p.y*.64+(.6-p.x)*.3);
    vec3 print=mix(rgb,plum,board*.81);
    // A small gilt maker's mark follows the slant of the bottom seam.
    float hem=1.0-smoothstep(.002,.004,abs(p.y-.9));
    hem*=smoothstep(.117,.126,p.x)*(1.-smoothstep(.842,.855,p.x));
    float ink=max(star(p-vec2(.142,.9)),star(p-vec2(.821,.9)));
    ink=max(ink,star((p-vec2(.61,.48))*.6));
    ink=max(ink,star(p-vec2(.684,.536)));
    float moon=smoothstep(.57,.90,rgb.r)*step(.25,p.y);
    vec3 gilt=mix(vec3(.894,.675,.404),vec3(.993,.868,.62),1.-smoothstep(.22,.82,p.y));
    print=mix(print,gilt,max(moon,max(hem*.56,ink)*board));
    COLOR=vec4(print,source.a)*room;
}
