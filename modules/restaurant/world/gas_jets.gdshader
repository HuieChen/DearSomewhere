shader_type canvas_item;
render_mode unshaded;

uniform float power : hint_range(0.0, 1.0);
uniform float clock_seconds;
uniform float height_px;
uniform bool flare;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

// Closest point on a section of the jet and its progress from port to tip.
vec2 section(vec2 p, vec2 a, vec2 b, float start, float end) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), .001), 0.0, 1.0);
	return vec2(length(p - a - ab * t), mix(start, end, t));
}

void fragment() {
	float mantle = 0.0;
	float body = 0.0;
	float core = 0.0;
	// The cap and the cylinder below it hide the ports on the far side.
	vec2 cap = vec2(point.x, point.y - clamp(point.y, -10.5, .4)) / vec2(41.5, 11.5);
	float clear_of_cap = smoothstep(.97, 1.05, length(cap));
	for (int i = 0; i < 22; i++) {
		float id = float(i);
		float a = (id + .5) * TAU / 22.0;
		vec2 ray = vec2(cos(a), sin(a));
		float near_side = .5 + .5 * ray.y;
		float phase = clock_seconds * 7.2 + a * 2.0;
		float wave = .52 * sin(phase) + .48 * sin(clock_seconds * 11.6 - id * 2.11);
		float strength = .91 + .12 * wave + .06 * sin(id * 13.13);
		vec2 root = vec2(ray.x * 39.7, -2.5 + ray.y * 8.8);
		vec2 reach = ray * vec2(4.0 + 23.0 * power * power, 2.0 + 6.5 * power * power);
		vec2 tip = root + reach * strength + vec2(wave * 2.6 * power, -height_px * strength);
		vec2 shoulder = mix(root, tip, .42) + ray * vec2(3.0 + 1.6 * power, 1.4);
		vec2 jet = section(point, root, shoulder, 0.0, .42);
		vec2 top = section(point, shoulder, tip, .42, 1.0);
		if (top.x < jet.x) { jet = top; }
		float u = jet.y;
		float radius = (1.9 + 4.4 * power) * (.80 + .32 * sin(PI * u)) * (1.0 - .80 * u);
		float d = jet.x / radius;
		float visible = mix(clear_of_cap, 1.0, smoothstep(-.12, .20, ray.y));
		float fade = visible * (1.0 - smoothstep(.48, 1.08, u));
		mantle = max(mantle, fade * (1.0 - smoothstep(.45, 2.05, d)));
		body = max(body, fade * (1.0 - smoothstep(.23, 1.05, d)) * (.78 + .22 * near_side));
		core = max(core, visible * (1.0 - smoothstep(.28, .76, u)) * (1.0 - smoothstep(.12, .67, d)));
	}
	vec3 edge = flare ? vec3(.84,.40,.16) : vec3(.28,.43,.76);
	vec3 blue = flare ? vec3(.98,.64,.28) : vec3(.26,.65,.88);
	vec3 light = flare ? vec3(1.0,.86,.62) : vec3(.63,.90,.89);
	vec3 rgb = mix(mix(edge, blue, body), light, core * .90);
	COLOR = vec4(rgb, clamp(mantle * .29 + body * .58 + core * .16, 0.0, .96));
}
