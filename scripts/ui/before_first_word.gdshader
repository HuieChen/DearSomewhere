shader_type canvas_item;
render_mode unshaded;
uniform sampler2D blank_page : source_color, filter_linear_mipmap, repeat_disable;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	// Coordinates in the supplied 1280 x 720 film. The writing sits
	// between the left thumb and the nib. Fade both plates as one.
	vec2 p = UV * vec2(1280.0, 720.0);
	vec2 edge = min(p - vec2(410.0, 511.0), vec2(593.0, 584.0) - p);
	float amount = smoothstep(0.0, 6.0, min(edge.x, edge.y));
	// Match the paper tone across the join using the same unprinted
	// point on both plates. This also works in linear colour space.
	vec2 swatch = vec2(504.0, 600.0) / vec2(1280.0, 720.0);
	vec4 page = texture(blank_page, UV);
	page.rgb += texture(TEXTURE, swatch).rgb - texture(blank_page, swatch).rgb;
	COLOR = tint * mix(texture(TEXTURE, UV), page, amount);
}
