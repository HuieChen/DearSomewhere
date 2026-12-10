shader_type canvas_item;
render_mode unshaded;
uniform float age : hint_range(0.0,1.0) = 0.0;
uniform bool edge_wear_only = false;
uniform bool reverse = false;
uniform float paper_seed = 0.0;
varying vec4 canvas_tint;
void vertex() { canvas_tint = COLOR; }
float grain(vec2 p) { return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float mottling(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0-2.0*f);
    return mix(mix(grain(cell),grain(cell+vec2(1.0,0.0)),f.x),
        mix(grain(cell+vec2(0.0,1.0)),grain(cell+vec2(1.0)),f.x),f.y);
}
void fragment() {
    vec4 source = texture(TEXTURE, UV);
    // A vertical turn shows the SAME sheet from behind. All physical marks
    // use this shared coordinate, including the edge silhouette and folds.
    vec2 sheet = vec2(reverse ? 1.0-UV.x : UV.x,UV.y);
    float edge = min(min(sheet.x,1.0-sheet.x),min(sheet.y,1.0-sheet.y));
    float old = smoothstep(0.55,1.0,age);
    float cloud = mottling(sheet*7.0+paper_seed);
    float fibre = mottling(sheet*vec2(126.0,71.0)+paper_seed);
    float edge_stain = (1.0-smoothstep(0.0,0.20,edge))*(0.35+0.65*cloud);
    vec3 paper = mix(vec3(0.99,0.978,0.948),vec3(0.81,0.716,0.545),age);
    paper -= vec3(0.065,0.076,0.070)*edge_stain*age;
    paper += (cloud-0.5)*0.045*age;
    vec3 ink = source.rgb;
    float luma = dot(ink,vec3(.299,.587,.114));
    ink = mix(ink,vec3(luma),age*0.46);
    ink = mix(ink,paper,age*(0.19+old*0.065));
    // Authored white margins vary in width. Match their paper to the back
    // without treating pale hair, clothing or the picture centre as a frame.
    float margin = (1.0-smoothstep(0.115,0.165,edge))*smoothstep(0.95,0.993,luma);
    vec3 treated = reverse ? paper : mix(ink,paper,margin*age);
    float foxing = 0.0;
    for (int i=0;i<13;i++) {
        float n = float(i)+paper_seed;
        vec2 spot = vec2(grain(vec2(n,3.1)),grain(vec2(n,7.7)));
        // Small, diffuse oxidised patches, concentrated around the margins.
        float radius = mix(0.005,0.022,grain(vec2(n,12.0)));
        float spot_edge = min(min(spot.x,1.0-spot.x),min(spot.y,1.0-spot.y));
        foxing += (1.0-smoothstep(radius*0.2,radius,length(sheet-spot)))
            *(1.0-smoothstep(0.08,0.35,spot_edge));
    }
    float fold_a = sheet.y-(0.64+0.026*sheet.x);
    float fold_b = sheet.x-(0.22+0.045*sheet.y);
    float folds = exp(-abs(fold_a)/0.0018)+exp(-abs(fold_b)/0.0013)*0.55;
    float fold_shadow = exp(-abs(fold_a+0.003)/0.0035)
        +exp(-abs(fold_b+0.002)/0.0025)*0.55;
    float scuff = (1.0-smoothstep(0.0,0.009+cloud*0.008,edge));
    treated -= vec3(0.08,0.11,0.13)*foxing*age;
    treated -= vec3(0.075,0.064,0.043)*fold_shadow*old;
    treated += vec3(0.11,0.102,0.078)*folds*old;
    treated = mix(treated,paper+vec3(0.065),scuff*old*0.48);
    treated += (fibre-0.5)*0.022*age;
    if (edge_wear_only && !reverse) {
        float rim = (1.0-smoothstep(.003,.026,edge))*smoothstep(.94,.99,luma);
        treated = mix(source.rgb,treated-vec3(.035,.045,.052)*(0.4+0.6*cloud),rim);
    }
    float worn_edge = mottling(sheet*vec2(165.0,143.0)+paper_seed)*0.0024*old;
    float alpha = smoothstep(worn_edge,worn_edge+0.0008,edge);
    float source_alpha = texture(TEXTURE,sheet).a;
    COLOR = vec4(treated,source_alpha*alpha)*canvas_tint;
}
