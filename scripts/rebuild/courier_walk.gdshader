shader_type canvas_item;
render_mode unshaded;
#include "res://scripts/rebuild/character_palette.gdshaderinc"
varying vec4 item_tint;
uniform vec2 upper_shift = vec2(0.0);
uniform float lamp_power = 0.;
uniform vec2 wick;
varying vec2 pavement;
void vertex() {
	item_tint = COLOR;
	pavement = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

// Filter the movie's native premultiplied colour and alpha together, then
// convert once for Godot's straight-alpha canvas blend. No contour erosion,
// colour key, or borrowed neighbour pigment: keep the supplied ink intact.
void fragment() {
	// Rigid upper-body registration removes the captured head-position jump.
	// The waist feathers this translation to zero; boots keep their exact UVs.
	vec2 at=UV;
	for(int i=0;i<2;i++)at=UV-upper_shift*(1.0-smoothstep(0.58,0.80,at.y));
	vec4 painted=texture(TEXTURE,at);
	vec3 rgb=painted.rgb/max(painted.a,0.0001);
	COLOR=vec4(character_pigment(rgb,item_tint.rgb),painted.a)*item_tint;
	if (lamp_power>0.) {
		vec2 delta = pavement-wick;
		float light = 1.-smoothstep(10.,238.,length(delta*vec2(1.,1.25)));
		COLOR.rgb += lamp_power*light*light*(vec3(.086,.053,.161) + rgb * vec3(.23,.17,.27));
	}
}
