shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float amount : hint_range(0.0,1.0) = 0.0;
void fragment() {
	vec4 original=texture(scene,SCREEN_UV);
	float ink=dot(original.rgb,vec3(0.299,0.587,0.114));
	COLOR=vec4(mix(original.rgb,vec3(ink*0.85+0.080,ink*0.82+0.065,ink*0.74+0.045),amount),original.a);
}
