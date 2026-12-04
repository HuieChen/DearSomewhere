shader_type canvas_item;
render_mode unshaded;

// The supplied backpack has its feathers painted into the same PNG as the bag.
// Reposition only the green pixels above the clasp, keeping the gold button in place.
float feather_mask(vec4 pixel, vec2 at) {
	float green = smoothstep(0.02, 0.10, pixel.g - pixel.r);
	return green * step(0.61, at.x) * (1.0 - smoothstep(0.393, 0.406, at.y));
}

void fragment() {
	const vec2 clasp = vec2(0.746, 0.385);
	vec2 feather_uv = clasp + (UV - clasp) / 0.74;
	vec4 bag = texture(TEXTURE, UV);
	vec4 feather = texture(TEXTURE, feather_uv);
	feather.a *= feather_mask(feather, feather_uv);
	bag.a *= 1.0 - feather_mask(bag, UV);
	float opacity = bag.a + feather.a * (1.0 - bag.a);
	vec3 pigment = (bag.rgb * bag.a + feather.rgb * feather.a * (1.0 - bag.a)) / max(opacity, 0.0001);
	COLOR = vec4(pigment, opacity);
}
