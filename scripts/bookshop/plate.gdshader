shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec3 bronze = texture(TEXTURE,UV).rgb;
	float value = dot(bronze,vec3(.3,.59,.11));
	vec3 ink = mix(vec3(.09,.14,.13),vec3(1.0,.92,.76),value);
	COLOR=vec4(mix(bronze,ink,.69),1.0);
}
