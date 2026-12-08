shader_type canvas_item;
render_mode unshaded, blend_disabled;

// All distances use the selected nebula's local frame. Positive z leads
// toward the photograph. The camera, stars and fog share this space.
uniform sampler3D grain : filter_linear, repeat_enable;
uniform vec3 eye;
uniform vec3 view_right;
uniform vec3 view_up;
uniform vec3 view_forward;
uniform float lens;
uniform float aspect;
uniform vec3 cool_ink;
uniform vec3 warm_ink;
uniform float phase;

vec2 center(float z) {
    return vec2(5.5 * sin(z * 0.033), 2.8 * sin(z * 0.057)) * smoothstep(0.0, 14.0, z);
}
float noise_at(vec3 p) {
    return texture(grain, p).r;
}
void fragment() {
    vec2 screen = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
    vec3 ray = normalize(view_forward + lens * (view_right * screen.x * aspect + view_up * screen.y));
    // Intersect a finite cylinder containing the meandering luminous bank.
    float a = max(dot(ray.xy, ray.xy), 0.00001);
    float b = dot(eye.xy, ray.xy);
    float disc = b*b - a*(dot(eye.xy,eye.xy)-36.0*36.0);
    float root = sqrt(max(disc,0.0));
    float far_t = min(114.0,(-b+root)/a);
    float near_t = max(0.0,(-b-root)/a);
    float dz = abs(ray.z) < 0.00001 ? 0.00001 : ray.z;
    vec2 slab = (vec2(-12.0,101.0)-eye.z)/dz;
    far_t = min(far_t,max(slab.x,slab.y));
    near_t = max(near_t,min(slab.x,slab.y));
    vec3 sum = vec3(0.0);
    float transmit = 1.0;
    if (disc > 0.0 && far_t > near_t) {
        float stride = (far_t-near_t)/48.0;
        for (int i=0; i<48; i++) {
            vec3 p = eye + ray * (near_t + (float(i)+0.5)*stride);
            vec2 cross_section = p.xy - center(p.z);
            cross_section.y *= 1.22;
            // Two broken banks spiral slowly through the bend. The breaks let
            // distant stars show through, even when looking into a wall.
            float radius = length(cross_section);
            vec2 axis = cross_section/max(radius,0.01);
            float along = p.z*.035+phase;
            float ridge_angle = dot(axis,vec2(cos(along),sin(along)));
            float ridges = smoothstep(.28,.91,abs(ridge_angle+.17));
            float open_end = smoothstep(60.0,101.0,p.z);
            float inner = 10.9 + 2.8*ridge_angle + 2.4*cos(p.z*0.084+phase) + 9.5*open_end;
            float coarse = noise_at(p*0.013+vec3(0.27,0.41,phase));
            float bank = radius-inner-(coarse-.5)*11.0;
            float envelope = smoothstep(-7.0,1.0,bank)*(1.0-smoothstep(3.0,11.0,bank))
                *smoothstep(-12.0,10.0,p.z)*(1.0-smoothstep(70.0,101.0,p.z));
            if (envelope>0.001) {
                vec3 grain_pos=vec3(p.x*.050+p.z*.009,p.y*.057,p.z*.036);
                float filament=noise_at(grain_pos+vec3(coarse*.31,phase,coarse*.16));
                float detail=noise_at(grain_pos*2.79+vec3(phase,.24,.81));
                float density=envelope*smoothstep(.27,.75,filament*.70+coarse*.30)
                    *(.50+.82*detail);
                float ribbon=noise_at(vec3((radius+coarse*4.9+cross_section.x*.25-cross_section.y*.20)*.112+p.z*.012, p.z*.019, coarse*.63+phase));
                float thread=smoothstep(.25,.88,ribbon)*(1.-smoothstep(.12,.31,abs(filament-.52)));
                float opacity=1.0-exp(-density*stride*(.028+.131*ridges)*(.46+thread));
                float edge=exp(-abs(bank+1.8)*.24);
                float lit=clamp(.40+cross_section.x*.022+cross_section.y*.013+.32*coarse,0.0,1.0);
                vec3 tint=mix(cool_ink,warm_ink,smoothstep(-.72,.8,ridge_angle+.9*(coarse-.5)));
                vec3 light=tint*(.25+.61*lit+.68*thread)+vec3(.37,.39,.48)*edge*(.2+.8*lit)*thread;
                sum+=transmit*opacity*light;
                transmit*=1.0-opacity;
                if (transmit<.025) {break;}
            }
        }
    }
    // Store straight colour; it will be composited once over the 4K sky.
    COLOR=vec4(sum/max(1.0-transmit,.001),1.0-transmit);
}
