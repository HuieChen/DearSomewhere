shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float amount : hint_range(0.0,1.0) = 0.0;
void fragment() {
	vec4 original=texture(scene,SCREEN_UV);
	float ink=dot(original.rgb,vec3(0.299,0.587,0.114));
	// Keep some of the painted room colours while the highlights turn ochre
	// and the shadows settle into soot brown.
	vec3 toasted=vec3(ink*0.90+0.115,ink*0.72+0.090,ink*0.46+0.045);
	float warmth=amount*(0.84+0.16*(1.0-ink));
	COLOR=vec4(mix(original.rgb,toasted,warmth),original.a);
}
