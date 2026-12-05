shader_type canvas_item;
render_mode unshaded;

uniform vec3 left_light = vec3(1.0);
uniform vec3 right_light = vec3(1.0);
uniform vec2 padded_scale = vec2(1.0);
varying vec4 canvas_tint;

void vertex() {
	canvas_tint = COLOR;
}

void fragment() {
	vec2 uv = (UV - 0.5) * padded_scale + 0.5;
	vec4 paper = texture(TEXTURE, uv);
	// The source is a 3x enlargement of a white-matted drawing. Sample
	// across the rim in source texels so its width stays stable at any scale.
	vec2 step_uv = TEXTURE_PIXEL_SIZE * 5.0;
	float west = texture(TEXTURE, uv - vec2(step_uv.x, 0.0)).a;
	float east = texture(TEXTURE, uv + vec2(step_uv.x, 0.0)).a;
	float north = texture(TEXTURE, uv - vec2(0.0, step_uv.y)).a;
	float south = texture(TEXTURE, uv + vec2(0.0, step_uv.y)).a;
	float rim = min(min(west, east), min(north, south));
	float aa = clamp(fwidth(rim) * 0.65, 0.12, 0.48);
	float coverage = paper.a * smoothstep(0.50 - aa, 0.50 + aa, rim);
	vec2 inward = vec2(east - west, south - north);
	vec3 inside = texture(TEXTURE, uv + inward * TEXTURE_PIXEL_SIZE * 9.0).rgb;
	vec3 albedo = mix(inside, paper.rgb, rim);
	vec3 light = mix(left_light, right_light, smoothstep(0.02, 0.98, uv.x));
	// A short, soft shadow follows the rolled silhouette, falling away from
	// the brighter side. Padding leaves room for it outside the paper.
	float fall_x = (right_light.r - left_light.r) * 18.0;
	vec2 below = uv - vec2(-fall_x, 5.0) * TEXTURE_PIXEL_SIZE;
	float shade = (texture(TEXTURE, below).a * 2.0
			+ texture(TEXTURE, below - step_uv).a
			+ texture(TEXTURE, below + step_uv).a) * 0.035;
	float alpha = coverage + shade * (1.0 - coverage);
	vec3 shaded = mix(light * vec3(0.19, 0.15, 0.14), albedo * light, coverage / max(alpha, 0.0001));
	COLOR = canvas_tint * vec4(shaded, alpha);
}
