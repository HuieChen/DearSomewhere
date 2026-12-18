shader_type canvas_item;

// Signed distances in the directory's 184 x 70 local coordinates.
// The paper and back fold share one ridge. Filter the silhouette once.
float coverage(float d) {
	float half_pixel = max(0.45, 0.6 * fwidth(d));
	return 1.0 - smoothstep(-half_pixel, half_pixel, d);
}

void fragment() {
	vec2 p = UV * vec2(184.0, 70.0);
	float t = clamp((p.y - 9.0) / 50.0, 0.0, 1.0);
	float left = 22.0 - 12.0 * t;
	float crease = 165.0 - 12.0 * t;
	float outer = 165.0 + 11.0 * t;
	float base = 59.0 - 5.0 * clamp((p.x - 153.0) / 23.0, 0.0, 1.0);
	float edge = max(max(left - p.x, p.x - outer), max(9.0 - p.y, p.y - base));
	float face = coverage(p.x - crease);
	vec3 paper = mix(vec3(0.89, 0.76, 0.56), vec3(0.80, 0.64, 0.44), t);
	paper += 0.065 * coverage(p.y - 11.0);
	paper -= 0.12 * coverage(57.0 - p.y);
	vec3 side = mix(vec3(0.61, 0.39, 0.22), vec3(0.40, 0.24, 0.13), t);
	float shadow = (1.0 - smoothstep(0.0, 7.0, abs(p.y - base - 0.7)))
			* smoothstep(4.0, 15.0, p.x) * (1.0 - smoothstep(172.0, 184.0, p.x));
	float mask = coverage(edge);
	float alpha = mask + (1.0 - mask) * 0.56 * shadow;
	vec3 dye = mix(vec3(0.16, 0.075, 0.03), mix(side, paper, face), mask / max(alpha, 0.001));
	COLOR *= vec4(dye, alpha);
}
