shader_type canvas_item;
render_mode unshaded;

uniform vec3 left_light = vec3(1.0);
uniform vec3 right_light = vec3(1.0);
varying vec4 canvas_tint;

void vertex() {
	canvas_tint = COLOR;
}

void fragment() {
	vec4 paper = texture(TEXTURE, UV);
	// The source is a 3x enlargement of a white-matted drawing. Sample
	// across the rim in source texels so its width stays stable at any scale.
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 5.0;
	float west = texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).a;
	float east = texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a;
	float north = texture(TEXTURE, UV - vec2(0.0, step_uv.y)).a;
	float south = texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a;
	float rim = min(min(west, east), min(north, south));
	float aa = clamp(fwidth(rim) * 0.65, 0.12, 0.48);
	float coverage = paper.a * smoothstep(0.50 - aa, 0.50 + aa, rim);
	vec2 inward = vec2(east - west, south - north);
	vec3 inside = texture(TEXTURE, UV + inward * TEXTURE_PIXEL_SIZE * 9.0).rgb;
	vec3 albedo = mix(inside, paper.rgb, rim);
	vec3 light = mix(left_light, right_light, smoothstep(0.02, 0.98, UV.x));
	COLOR = canvas_tint * vec4(albedo * light, coverage);
}
