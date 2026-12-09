shader_type canvas_item;
render_mode unshaded;
// Dry fibres along the line of the tear catch different amounts of light.
varying vec2 paper_point;
void vertex() {
    paper_point = VERTEX;
}
void fragment() {
    float strand = sin(dot(paper_point,vec2(.77,1.53))) * .5 + .5;
    COLOR.rgb *= .88 + strand * .12;
    COLOR.a *= .62 + strand * .38;
}
