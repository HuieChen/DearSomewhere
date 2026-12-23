shader_type canvas_item;
// Illustrative cooking dose, not a calibrated chemical or temperature model.
uniform float cooked : hint_range(0.0, 1.0) = 0.0;
uniform float browned : hint_range(0.0, 1.0) = 0.0;
uniform float charred : hint_range(0.0, 1.0) = 0.0;
uniform int food_profile = 0;
uniform float softened = 0.0;
uniform float retained_moisture = 0.0;
uniform float juice_amount = 0.0;
uniform vec4 film_color : source_color = vec4(0.7,0.2,0.1,1.0);
uniform float film_amount = 0.0;
uniform float film_spread = 0.0;
uniform vec2 film_origin = vec2(0.5,0.35);
uniform float film_thin = 0.0;
uniform float oil_gloss = 0.0;
uniform float pepper_amount = 0.0;
uniform float salt_amount = 0.0;
uniform bool use_source_mask = false;
uniform sampler2D source_mask : filter_linear, repeat_disable;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float contact_patch(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(tile), grain(tile + vec2(1.0, 0.0)), f.x), mix(grain(tile + vec2(0.0, 1.0)), grain(tile + vec2(1.0)), f.x), f.y);
}

// Keep the painted texture and cut UVs intact. Only tighten transitions
// when one source texel spans several pixels in the current view.
varying vec4 paint_tint;
void vertex() {
	paint_tint = COLOR;
}

void fragment() {
	// Sample the canvas texture here. Some renderers lose the built-in
	// texture's sampler when it passes through a helper argument.
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	vec4 source = COLOR;
	vec2 p = uv / texel;
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	float amount = 1.0 - smoothstep(0.22, 0.86, footprint);
	if (amount > 0.0 && paint_tint.a >= 0.5 && max(texel.x, texel.y) <= 0.04) {
		vec4 c = textureLod(TEXTURE, uv, 0.0);
		vec2 x = vec2(texel.x, 0.0);
		vec2 y = vec2(0.0, texel.y);
		vec4 l = textureLod(TEXTURE, uv - x, 0.0);
		vec4 r = textureLod(TEXTURE, uv + x, 0.0);
		vec4 u = textureLod(TEXTURE, uv - y, 0.0);
		vec4 d = textureLod(TEXTURE, uv + y, 0.0);
		// Transparent texels must not introduce outlines. Never go beyond the
		// lightest and darkest local paint, even on a tiny specular dab.
		vec3 low = min(min(l.rgb,r.rgb), min(u.rgb,d.rgb));
		vec3 high = max(max(l.rgb,r.rgb), max(u.rgb,d.rgb));
		vec3 detail = c.rgb - (l.rgb + r.rgb + u.rgb + d.rgb) * 0.25;
		float edge_coverage = min(min(l.a,r.a),min(u.a,d.a));
		vec3 crisp = clamp(c.rgb + detail * 0.70, min(c.rgb,low), max(c.rgb,high));
		c.rgb = mix(c.rgb, crisp, edge_coverage);
		// Replace the light/dark matte of magnified sprites with paint
		// from just inside the same contour. Never expand the silhouette.
		vec2 inward = vec2(r.a - l.a, d.a - u.a);
		// The small potato JPEG has an opaque strip of pale matte one pixel
		// inside its alpha. Find the silhouette two samples away as well.
		if (textureSize(TEXTURE,0) == ivec2(140,148)) {
			float west = textureLod(TEXTURE,uv-2.0*x,0.0).a;
			float east = textureLod(TEXTURE,uv+2.0*x,0.0).a;
			float north = textureLod(TEXTURE,uv-2.0*y,0.0).a;
			float south = textureLod(TEXTURE,uv+2.0*y,0.0).a;
			inward += vec2(east-west,south-north);
			edge_coverage = min(edge_coverage,min(min(west,east),min(north,south)));
		}
		float slope = length(inward);
		if (slope > 0.03 && edge_coverage < 0.98) {
			vec4 interior = textureLod(TEXTURE, uv + texel * inward * (1.95 / slope), 0.0);
			c.rgb = mix(c.rgb, interior.rgb, (1.0-smoothstep(0.25,0.98,edge_coverage))*interior.a);
		}
		float antialias = clamp(footprint * 0.65, 0.11, 0.42);
		c.a = smoothstep(0.52-antialias, 0.52+antialias, c.a);
		source = mix(COLOR, c * paint_tint, amount);
	}
	float luminance = dot(source.rgb, vec3(0.299, 0.587, 0.114));
	vec3 done = source.rgb;
	if (food_profile == 1) {
		// Protein loses its raw red/pink pigment while its painted texture stays.
		done = vec3(0.88, 0.72, 0.53) * (0.40 + luminance * 0.74);
	} else if (food_profile == 2) {
		done = source.rgb * vec3(0.73, 0.85, 0.61);
	} else if (food_profile == 3) {
		// Mushroom flesh softens from ivory to warm umber. A dry contact
		// face may darken separately, while the moist cut stays lighter.
		done = mix(source.rgb, vec3(0.67, 0.46, 0.28) * (0.38 + luminance * 0.84), 0.76);
	} else if (food_profile == 4) {
		// The watery flesh goes gold-green, leaving the printed skin intact.
		done = source.rgb * vec3(0.77, 0.83, 0.51) + luminance * vec3(0.11, 0.065, 0.027);
	} else if (food_profile == 5) {
		// Roots keep their pigment. Cooked faces lose the bright raw grain.
		done = mix(source.rgb * vec3(0.87, 0.65, 0.47), vec3(luminance * 1.30, luminance * 0.83, luminance * 0.39), 0.35);
		// Carrot tops wilt to olive while the root keeps its amber flesh.
		float leaf = smoothstep(-0.06,0.06,source.g-source.r) * smoothstep(0.07,0.24,source.g-source.b);
		done = mix(done, vec3(0.37,0.36,0.13)*(0.45+luminance*0.72),leaf);
	} else if (food_profile == 6) {
		// Soft onion loses its chalky face, while the curved layers keep their grain.
		done = mix(source.rgb * vec3(0.95,0.87,0.66), vec3(0.81,0.62,0.37)*(0.39+luminance*0.78),0.55);
	} else if (food_profile == 7) {
		// Stewed tomato and blistered pepper keep their original pigment.
		done = source.rgb * vec3(0.88,0.70,0.48) + luminance * vec3(0.13,0.065,0.032);
	} else {
		done = source.rgb * vec3(1.02, 0.89, 0.70);
	}
	// A hot face sets in islands while its cooler interior keeps the raw
	// pigment. The transition is continuous and follows the cut texture.
	float middle = cooked * (1.0-cooked) * 4.0;
	float contact = contact_patch(UV * vec2(5.0,8.0));
	float setting = clamp(cooked + middle * (contact-.45) * .72,0.0,1.0);
	vec3 pigment = mix(source.rgb, done, setting * (food_profile >= 3 ? 0.95 : 0.89));
	if (food_profile == 1) {
		pigment += vec3(.11,.074,.044)*middle*smoothstep(.48,.80,contact);
	} else if (food_profile == 2) {
		pigment.g += .085*middle*(.65+contact);
	} else if (food_profile == 6) {
		pigment += vec3(.085,.062,.051)*middle*(.55+contact);
	}
	// Stable uneven contact browning. UV follows each original ingredient,
	// including the same surface clipped into independently simulated slices.
	float toast = smoothstep(0.2, 0.8, contact_patch(UV * 12.0));
	float dry_grain = contact_patch(UV * vec2(39.0,31.0) + vec2(9.0,4.0));
	float edge_sear = smoothstep(0.59,0.87,contact_patch(UV*vec2(8.0,11.0)));
	pigment = mix(pigment,pigment * vec3(0.73,0.58,0.46),cooked * edge_sear * (0.22 + 0.42*dry_grain));
	if (food_profile >= 3) {
		float glaze = smoothstep(0.45, 0.85, contact_patch(UV * vec2(16.0, 29.0)));
		float wet = cooked * retained_moisture * (0.35+softened);
		// Moist highlights follow the food UV, including after lifting and plating.
		float sheen = smoothstep(0.56,0.81,contact_patch(UV*vec2(7.0,31.0)+vec2(12.0,-4.0)));
		pigment += vec3(0.22,0.17,0.095)*wet*(0.30*glaze+0.46*sheen);
		float ridges = smoothstep(0.67,0.83,contact_patch(UV * vec2(10.0,38.0)));
		pigment = mix(pigment,vec3(1.0,0.86,0.61),juice_amount * (0.15*sheen+0.28*ridges));
	}
	pigment = mix(pigment, pigment * vec3(0.57, 0.34, 0.16), browned * (0.3 + 0.5 * toast));
	float scorch = smoothstep(.025, .87, charred*(.72+.57*toast+.45*edge_sear));
	pigment = mix(pigment, vec3(0.12, 0.09, 0.065) * (0.65 + luminance * 0.4), scorch);
	float radius = mix(0.10,0.34,film_amount)+film_spread*0.65;
	float distance_to_pour = length((UV-film_origin)*vec2(1.0,0.72));
	float stripe = sin(UV.x*42.0+sin(UV.y*17.0))*0.03*(1.0-film_spread);
	float mask = 1.0-smoothstep(radius-0.08,radius+0.08,distance_to_pour+stripe);
	float coverage = mask*film_amount*mix(0.82,0.56,film_thin);
	vec3 film = film_color.rgb*(0.62+luminance*0.55);
	pigment=mix(pigment,film,coverage);
	pigment+=vec3(0.16,0.12,0.055)*oil_gloss*pow(toast,4.0);
	float granule=step(0.975,grain(floor(UV*70.0)));
	pigment=mix(pigment,vec3(0.13,0.09,0.055),granule*pepper_amount);
	pigment=mix(pigment,vec3(0.96,0.93,0.82),granule*salt_amount*0.55);
	// A restrained warm bounce shared by shelves, hands, cooking and photos.
	pigment = mix(vec3(dot(pigment, vec3(0.299, 0.587, 0.114))), pigment, 0.97) * vec3(1.008, 0.992, 0.963);
	float silhouette = use_source_mask ? texture(source_mask, UV).a : 1.0;
	COLOR = vec4(pigment, source.a * silhouette);
}
