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
	// Smooth curves fitted to both long edges of the supplied 2700 x 450
	// matte. Keep the curls and the little tear at the lower right.
	vec2 p = uv * vec2(2700.0, 450.0);
	float t = clamp((p.x - 218.0) / 2246.0, 0.0, 1.0);
	float top = (((262.74*t - 559.49)*t + 501.63)*t - 259.36)*t + 121.27;
	float bottom = (((-37.71*t + 39.80)*t + 50.04)*t - 93.44)*t + 395.90;
	float body = smoothstep(203.0, 250.0, p.x) * (1.0 - smoothstep(2420.0, 2465.0, p.x));
	float tear = smoothstep(2275.0, 2305.0, p.x) * (1.0 - smoothstep(2395.0, 2425.0, p.x));
	body *= 1.0 - tear * smoothstep(280.0, 330.0, p.y);
	float distance_in = min(p.y - top, bottom - p.y);
	float pixel = max(fwidth(distance_in) * 0.86, 0.9);
	vec2 interior_uv = vec2(uv.x, clamp(p.y, top + 7.0, bottom - 7.0) / 450.0);
	vec4 sheet = vec4(texture(TEXTURE, interior_uv).rgb, smoothstep(-pixel, pixel, distance_in));
	if (body < 1.0) {
		vec4 paper = texture(TEXTURE, uv);
		// The source is a 3x enlargement of a white-matted drawing. Sample
		// across the rim in source texels so its width stays stable at any scale.
		vec2 step_uv = TEXTURE_PIXEL_SIZE * 8.0;
		float west = texture(TEXTURE, uv - vec2(step_uv.x, 0.0)).a;
		float east = texture(TEXTURE, uv + vec2(step_uv.x, 0.0)).a;
		float north = texture(TEXTURE, uv - vec2(0.0, step_uv.y)).a;
		float south = texture(TEXTURE, uv + vec2(0.0, step_uv.y)).a;
		vec2 inward = vec2(east - west, south - north);
		vec2 normal = inward / max(length(inward), 0.01);
		vec2 tangent = vec2(-normal.y, normal.x) * TEXTURE_PIXEL_SIZE;
		vec2 edge = uv - normal * TEXTURE_PIXEL_SIZE * 5.0;
		// Follow the contour rather than sharpening the stairs in the JPEG matte.
		// The two rows average across the fringe; the long axis follows the line.
		vec2 across = normal * TEXTURE_PIXEL_SIZE * 2.4;
		float a = texture(TEXTURE, edge - tangent * 10.0 - across).a
				+ texture(TEXTURE, edge - tangent * 10.0 + across).a
				+ texture(TEXTURE, edge + tangent * 10.0 - across).a
				+ texture(TEXTURE, edge + tangent * 10.0 + across).a;
		a += 2.0 * (texture(TEXTURE, edge - across).a + texture(TEXTURE, edge + across).a);
		float coverage = smoothstep(0.23, 0.77, a * 0.125);
		float rim = min(min(west, east), min(north, south));
		vec3 inside = texture(TEXTURE, uv + normal * TEXTURE_PIXEL_SIZE * 12.0).rgb;
		vec3 albedo = mix(inside, paper.rgb, smoothstep(0.65, 1.0, rim));
		sheet = mix(vec4(albedo, coverage), sheet, body);
	}
	vec3 light = mix(left_light, right_light, smoothstep(0.02, 0.98, uv.x));
	// A short, soft shadow follows the rolled silhouette, falling away from
	// the brighter side. Padding leaves room for it outside the paper.
	float fall_x = (right_light.r - left_light.r) * 18.0;
	vec2 below = uv - vec2(-fall_x, 5.0) * TEXTURE_PIXEL_SIZE;
	float shade = smoothstep(-6.0, 6.0, min(p.y - 5.0 - top, bottom - p.y + 5.0));
	if (body < 1.0) {
		vec2 spread = TEXTURE_PIXEL_SIZE * 5.0;
		float curl_shade = (texture(TEXTURE, below).a * 2.0
				+ texture(TEXTURE, below - spread).a + texture(TEXTURE, below + spread).a) * 0.25;
		shade = mix(curl_shade, shade, body);
	}
	float alpha = sheet.a + shade * 0.14 * (1.0 - sheet.a);
	vec3 shaded = mix(light * vec3(0.19, 0.15, 0.14), sheet.rgb * light, sheet.a / max(alpha, 0.0001));
	COLOR = canvas_tint * vec4(shaded, alpha);
}
