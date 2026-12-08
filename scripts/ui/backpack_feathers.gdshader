shader_type canvas_item;
render_mode unshaded;
uniform vec2 clasp = vec2(0.746, 0.385);
uniform float feather_boundary = 0.4;
uniform float feather_scale = 0.74;

// The supplied backpack has its feathers painted into the same PNG as the bag.
// Reposition only the green pixels above the clasp, keeping the gold button in place.
float feather_mask(vec4 pixel, vec2 at) {
	float green = smoothstep(0.02, 0.10, pixel.g - pixel.r);
	return green * step(0.61, at.x) * (1.0 - smoothstep(feather_boundary-0.007, feather_boundary+0.006, at.y));
}

varying vec4 canvas_tint;

void vertex() {
    canvas_tint = COLOR;
}

void fragment() {
	vec2 feather_uv = clasp + (UV - clasp) / feather_scale;
	vec4 bag = texture(TEXTURE, UV);
	vec4 feather = texture(TEXTURE, feather_uv);
	feather.a *= feather_mask(feather, feather_uv);
	bag.a *= 1.0 - feather_mask(bag, UV);
	float opacity = bag.a + feather.a * (1.0 - bag.a);
	vec3 pigment = (bag.rgb * bag.a + feather.rgb * feather.a * (1.0 - bag.a)) / max(opacity, 0.0001);
	COLOR = vec4(pigment, opacity);
    COLOR *= canvas_tint;
}
