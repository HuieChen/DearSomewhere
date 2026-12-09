shader_type canvas_item;
render_mode unshaded;

uniform float available[5];
uniform vec2 wax_center = vec2(316.0, 448.0);
uniform float lift = 0.0;
const vec2 sheet_size = vec2(1920.0, 1080.0);
const vec2 seals[5] = {vec2(316.,448.),vec2(600.,760.),vec2(977.,422.),vec2(1386.,749.),vec2(1585.,432.)};
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 point = UV * sheet_size;
	vec2 delta = point - wax_center;
	float influence = 1.0 - smoothstep(37.0, 68.0, length(delta));
	vec2 painted_uv = UV + influence * lift * (vec2(0.0, 2.5) - delta * 0.048) / sheet_size;
	vec4 paper = texture(TEXTURE, painted_uv);
	// Rose in the timber and gentle peach in the paper, while keeping the painted shadows.
	float light = dot(paper.rgb, vec3(.299,.587,.114));
	vec3 warm = mix(vec3(.045,.012,.008),vec3(.014,-.012,-.054),light);
	paper.rgb = clamp(paper.rgb + warm + influence * max(lift,0.0) * vec3(.058,.031,.012),0.0,1.0);
	for (int i=0; i<5; i++) {
		float seal = 1.0 - smoothstep(37.0,47.0,length(point-seals[i]));
		paper.rgb = mix(paper.rgb,vec3(light*.99+.09,light*.90+.08,light*.82+.064),seal*(1.0-available[i])*.72);
	}
	COLOR = paper * tint;
}
