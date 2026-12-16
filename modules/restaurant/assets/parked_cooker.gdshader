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
	// The source paintings shrink by 2–8x at the window. Integrate the
	// footprint before choosing a tone so a thin rim doesn't sparkle or
	// acquire a black fringe from transparent pixels.
	vec2 dx = dFdx(UV) * .25;
	vec2 dy = dFdy(UV) * .25;
	vec4 a = texture(TEXTURE, UV - dx - dy);
	vec4 b = texture(TEXTURE, UV + dx - dy);
	vec4 c = texture(TEXTURE, UV - dx + dy);
	vec4 d = texture(TEXTURE, UV + dx + dy);
	float coverage = a.a + b.a + c.a + d.a;
	vec4 paint = vec4((a.rgb*a.a + b.rgb*b.a + c.rgb*c.a + d.rgb*d.a)
			/ max(coverage, .001), coverage * .25);
	float value = dot(paint.rgb, vec3(.30, .59, .11));
	vec3 ink;
	if (skillet) {
		// The window lights the left shoulder. The lower wall picks up
		// the colour of the wood, leaving the inside a cooler grey.
		float facing = 1.0 - smoothstep(.12, .56, UV.x);
		float wall = smoothstep(.57, .71, UV.y);
		ink = mix(vec3(.348,.307,.293), vec3(.486,.444,.402),
				smoothstep(.178, .223, value));
		ink += vec3(.062,.044,.029) * facing;
		ink += vec3(.073,.046,.020) * wall;
		ink = mix(ink, vec3(.647,.565,.49), smoothstep(.282,.405,value));
		ink = mix(ink, paint.rgb, .063);
	} else {
		// Umber supports and cream enamel. Keep the orange control distinct.
		ink = mix(vec3(.532,.412,.329), vec3(.683,.54,.414),
				smoothstep(.33,.5,value));
		ink = mix(ink, vec3(.843,.723,.572), smoothstep(.54,.68,value));
		ink = mix(ink, vec3(.944,.849,.689), smoothstep(.729,.825,value));
		ink = mix(ink, paint.rgb, .085);
		float dial = smoothstep(.22, .36, paint.r - paint.g);
		ink = mix(ink, mix(paint.rgb, vec3(.85, .532, .343), .73), dial);
		// Short contact shadow on the grate, never on the stove's front.
		float radius = length((UV - vec2(.5, .31)) / vec2(.39, .208));
		ink *= .81 + .19 * smoothstep(.83, 1.0, radius);
	}
	COLOR = vec4(ink, paint.a) * room_tint;
}
