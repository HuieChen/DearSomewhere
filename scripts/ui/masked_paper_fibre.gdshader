shader_type canvas_item;
#include "res://scripts/ui/paper_fibre.gdshaderinc"
// The painted rack supplies the colours. Only the visible paper receives fibres.
void fragment() {
    vec4 fibre = texture(fibre_mask, UV);
    COLOR = vec4(fibre.rgb, fibre.a * texture(TEXTURE, UV).a);
}
