shader_type canvas_item;
render_mode unshaded;

// Only the binding and outer silhouette come from the sprite. Page interiors
// are fully opaque stationery, including where the source alpha is uneven.
uniform sampler2D fibre : filter_linear, repeat_enable;
uniform float age : hint_range(0.0,1.0) = 0.0;
uniform float grain : hint_range(0.0,1.0) = 0.057;
uniform bool leaf = false;
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	vec2 u=UV;
	float hem=min(min(u.x,1.0-u.x),min(u.y,0.932-u.y));
	float hinge=abs(u.x-0.497);
	float edge=1.0-smoothstep(0.042,0.085,hem);
	float fold=1.0-smoothstep(0.0,0.018,hinge);
	float tissue=texture(fibre,u*vec2(1.8,1.2)).a;
	vec3 ivory=vec3(1.0,0.949,0.844);
	vec3 paper=mix(ivory,vec3(.70,.50,.30),tissue*grain*2.2);
	paper-=vec3(.012,.020,.035)*age;
	paper-=vec3(.08,.12,.14)*age*(edge+fold)*(.56+tissue*2.);
	bool interior=u.x>.05 && u.x<.95 && u.y>.095 && u.y<.85;
	bool seam=hinge<.0048 && src.g<.695;
	bool stock=(interior || (src.a>.65 && src.g>.855 && src.r>.897)) && !seam;
	if (leaf) {
		COLOR=vec4(paper,1.0);
	} else if(stock) {
		COLOR=vec4(paper,interior ? 1.0:smoothstep(.58,.90,src.a));
	} else {
		COLOR=vec4(src.rgb,smoothstep(.19,.76,src.a));
	}
}
