shader_type canvas_item;

// The painting and the water share one spout. Soften only the fine speckle
// inside each colour, retaining the painted highlight and silhouette.
void fragment(){
	vec4 ink = texture(TEXTURE, UV);
	vec3 wash = texture(TEXTURE, UV, 1.35).rgb;
	vec3 base = mix(ink.rgb, wash, .74 * (1.0 - smoothstep(.048,.18,distance(wash,ink.rgb))));
	float sage = smoothstep(-.014,.05,base.g-base.r);
	float ochre = smoothstep(.10,.27,base.r-base.b);
	float enamel = smoothstep(.66,.91,base.r)*ochre;
	base += sage * vec3(-.025,.010,.023);
	base += enamel * vec3(-.010,-.009,.035);
	base += (1.0-enamel)*ochre * vec3(-.014,.003,.019);
	COLOR=vec4(base,ink.a);
}
