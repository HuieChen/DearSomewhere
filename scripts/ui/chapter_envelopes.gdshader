shader_type canvas_item;
render_mode unshaded;

uniform float available[5];
uniform vec2 wax_center = vec2(316.0, 448.0);
uniform float lift = 0.0;
uniform bool localize_ink = false;
uniform vec3 ink_poses[5];
uniform sampler2D paper_source : filter_linear;
const vec2 sheet_size = vec2(1920.0, 1080.0);
const vec3 luminance = vec3(.299, .587, .114);
const vec3 paper_shadow = vec3(239., 224., 175.) / 255.0;
const vec3 paper_light = vec3(247., 239., 211.) / 255.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

bool is_paper(vec3 color) {
	vec3 shade = paper_light - paper_shadow;
	float along = clamp(dot(color - paper_shadow, shade) / dot(shade, shade), 0.0, 1.0);
	return distance(color, paper_shadow + shade * along) < .013;
}

vec3 paper_under_ink(vec2 uv, vec3 painted) {
	const vec2 tap_directions[8] = {
		vec2(1., 0.), vec2(-1., 0.), vec2(0., 1.), vec2(0., -1.),
		vec2(.707, .707), vec2(.707, -.707), vec2(-.707, .707), vec2(-.707, -.707)
	};
	for (int i = 0; i < 5; i++) {
		vec3 pose = ink_poses[i];
		vec2 shift = uv * sheet_size - pose.xy;
		vec2 axis = vec2(cos(pose.z), sin(pose.z));
		vec2 flap = vec2(dot(shift, axis), dot(shift, vec2(-axis.y, axis.x)));
		if (abs(flap.x) > 81.0 || abs(flap.y) > 24.0) {
			continue;
		}
		// Ink is darker than both tones of the paper. Repair each stroke from
		// its nearest ink-free neighbours so the painted shadow survives.
		// The gold fold can touch the cleanup area on the slanted flaps.
		if (is_paper(painted) || painted.r - painted.g > .072) {
			return painted;
		}
		for (float radius = 2.0; radius <= 8.0; radius += 2.0) {
			vec3 samples = vec3(0.);
			float count = 0.0;
			for (int direction = 0; direction < 8; direction++) {
				vec3 neighbour = texture(paper_source, uv + radius * tap_directions[direction] / sheet_size).rgb;
				if (is_paper(neighbour)) {
					samples += neighbour;
					count += 1.0;
				}
			}
			if (count > 0.0) {
				return samples / count;
			}
		}
	}
	return painted;
}

void fragment() {
	const vec2 seals[5] = {vec2(316.,448.),vec2(600.,760.),vec2(977.,422.),vec2(1386.,749.),vec2(1585.,432.)};
	vec2 point = UV * sheet_size;
	vec2 delta = point - wax_center;
	float influence = 1.0 - smoothstep(37.0, 68.0, length(delta));
	vec2 painted_uv = UV + influence * lift * (vec2(0.0, 2.5) - delta * 0.048) / sheet_size;
	vec4 paper = texture(TEXTURE, painted_uv);
	if (localize_ink) {
		paper.rgb = paper_under_ink(painted_uv, paper.rgb);
	}
	// Rose in the timber and gentle peach in the paper, while keeping the painted shadows.
	float light = dot(paper.rgb, luminance);
	vec3 warm = mix(vec3(.045,.012,.008),vec3(.014,-.012,-.054),light);
	paper.rgb = clamp(paper.rgb + warm + influence * max(lift,0.0) * vec3(.058,.031,.012),0.0,1.0);
	for (int i=0; i<5; i++) {
		float seal = 1.0 - smoothstep(37.0,47.0,length(point-seals[i]));
		paper.rgb = mix(paper.rgb,vec3(light*.99+.09,light*.90+.08,light*.82+.064),seal*(1.0-available[i])*.72);
	}
	COLOR = paper * tint;
}
