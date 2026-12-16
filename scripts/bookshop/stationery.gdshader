shader_type canvas_item;
render_mode unshaded;

// Only the binding and outer silhouette come from the sprite. Page interiors
// are fully opaque stationery, including where the source alpha is uneven.
uniform sampler2D fibre : filter_linear, repeat_enable;
uniform float age : hint_range(0.0,1.0) = 0.0;
uniform float seed : hint_range(0.0,1.0) = 0.0;
uniform float grain : hint_range(0.0,1.0) = 0.057;
uniform bool leaf = false;
uniform vec4 cloth : source_color = vec4(0.0);

// Local measurements use the 1536 × 1024 drawing. Corner wear stays inside
// the unused margin. No glyphs or lines are removed, even on the oldest copy.
vec3 corner(vec3 page, vec2 p, float reach, float wear) {
	float crease = p.x + p.y - reach;
	float rim = min(reach - p.x,reach - p.y);
	float curl = smoothstep(-1.0,1.0,crease) * smoothstep(-.7,.7,rim);
	float k = clamp(crease / reach,0.,1.);
	float shade = (1.0 - smoothstep(0.,6.,-rim)) * smoothstep(0.,4.,crease);
	vec3 below = page - vec3(.078,.099,.125) * (1.0 - smoothstep(-3.,1.,crease));
	below -= vec3(.075,.065,.055) * shade;
	vec3 turn = page + vec3(.046,.064,.092) * (1.0 - k)
		- vec3(.045,.061,.083) * k;
	turn -= vec3(.10,.13,.14) * (1.0-smoothstep(0.,2.2,abs(crease)));
	return mix(page,mix(below,turn,curl),wear);
}
void fragment(){
	vec4 src=texture(TEXTURE,UV);
	vec2 u=UV;
	float hem=min(min(u.x,1.0-u.x),min(u.y,0.932-u.y));
	float hinge=abs(u.x-0.497);
	float edge=1.0-smoothstep(0.042,0.085,hem);
	float fold=1.0-smoothstep(0.0,0.018,hinge);
	float variety=step(.000001,seed);
	float pitch=fract(seed*137.47);
	float warm=fract(seed*257.73);
	vec2 fibre_uv=u*vec2(1.8,1.2)*(1.0+variety*(pitch-.5)*.49)+vec2(seed,warm);
	float tissue=texture(fibre,fibre_uv).a;
	vec3 ivory=vec3(1.0,0.949,0.844);
	ivory+=vec3(-.008,.017,.053)*(warm-.5)*variety;
	vec3 paper=mix(ivory,vec3(.70,.50,.30),tissue*grain*(2.2+pitch*2.5));
	paper-=vec3(.014,.041,.079)*age;
	paper-=vec3(.09,.139,.18)*age*(edge+fold)*(.56+tissue*2.);
	bool interior=u.x>.05 && u.x<.95 && u.y>.095 && u.y<.85;
	bool seam=hinge<.0048 && src.g<.695;
	bool stock=(interior || (src.a>.65 && src.g>.855 && src.r>.897)) && !seam;
	if (leaf) {
		COLOR=vec4(paper,1.0);
	} else if(stock) {
		if (seed>0.0 && age>.23) {
			vec2 pos=u*vec2(1536.,1024.);
			vec2 local=warm>.5 ? vec2(1464.-pos.x,pos.y-42.) : vec2(pos.x-57.,882.-pos.y);
			float width=17.+age*(24.+pitch*21.);
			paper=corner(paper,local,width,smoothstep(.23,.55,age));
			// Shallow chips reveal the darker leaves underneath.
			float across=warm>.5 ? pos.x-59. : 1467.-pos.x;
			float along=abs(pos.y-(342.+392.*pitch));
			float chip=1.0-smoothstep(0.,1.6,across+along*.65-12.*age);
			paper-=vec3(.099,.12,.156)*chip*smoothstep(.45,.88,age);
		}
		COLOR=vec4(paper,interior ? 1.0:smoothstep(.58,.90,src.a));
	} else {
		vec3 edge_ink=src.rgb;
		if(cloth.a>.0 && src.r>src.g*1.55 && src.g<.52) {
			edge_ink=mix(src.rgb,cloth.rgb*(src.r/.67),cloth.a);
		}
		COLOR=vec4(edge_ink,smoothstep(.19,.76,src.a));
	}
}
