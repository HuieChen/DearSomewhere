shader_type canvas_item;
render_mode unshaded;

// Only the resting cookware at the window uses this palette. Preserve the
// silhouettes, the dial and the broad painted changes of plane.
uniform bool skillet = false;
varying vec4 room_tint;

void vertex() {
	room_tint = COLOR;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	float value = dot(paint.rgb, vec3(.30, .59, .11));
	vec3 ink;
	if (skillet) {
		// Warm slate, a lighter well and a narrow clay-grey lip.
		ink = mix(vec3(.285, .258, .269), vec3(.378, .351, .358),
				smoothstep(.186, .232, value));
		ink = mix(ink, vec3(.652, .566, .485), smoothstep(.30, .43, value));
		ink = mix(ink, paint.rgb, .14);
	} else {
		// Umber supports and cream enamel. Keep the orange control distinct.
		ink = mix(vec3(.452, .347, .296), vec3(.621, .504, .406),
				smoothstep(.32, .53, value));
		ink = mix(ink, vec3(.79, .735, .59), smoothstep(.53, .69, value));
		ink = mix(ink, vec3(.941, .84, .674), smoothstep(.74, .86, value));
		ink = mix(ink, paint.rgb, .23);
		float dial = smoothstep(.22, .36, paint.r - paint.g);
		ink = mix(ink, mix(paint.rgb, vec3(.91, .519, .346), .53), dial);
		// Short contact shadow on the grate, never on the stove's front.
		float radius = length((UV - vec2(.5, .31)) / vec2(.39, .208));
		ink *= .77 + .23 * smoothstep(.86, 1.0, radius);
	}
	COLOR = vec4(ink, paint.a) * room_tint;
}
