shader_type canvas_item;
render_mode unshaded, blend_disabled;

// All distances use the selected nebula's local frame. Positive z leads
// toward the photograph. The camera, stars and fog share this space.
uniform sampler3D grain : filter_linear, repeat_enable;
uniform vec3 eye;
uniform float flow_angle;
uniform int samples = 26;
uniform float entrance_z;
uniform sampler2D survey : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 view_right;
uniform vec3 view_up;
uniform vec3 view_forward;
uniform float lens;
uniform float aspect;
uniform vec3 cool_ink;
uniform vec3 warm_ink;
uniform float phase;
uniform sampler3D measured_density : filter_linear, repeat_disable;
uniform vec3 volume_center;
uniform float volume_width;
uniform vec3 volume_pigment;
uniform float measured_gain = 0.0;

vec2 center(float z, float entry) {
    return vec2(3.0 + 4.0 * sin(z * TAU / 512.0), 2.0 * cos(z * TAU / 512.0)) * smoothstep(0.0, 25.0, entry);
}
float noise_at(vec3 p) {
    return texture(grain, p).r;
}
vec4 measured_cloud(vec3 ray,vec3 wind) {
    vec3 origin=(eye-volume_center)/volume_width+vec3(.5);
    vec3 safe_ray=mix(vec3(-1.0),vec3(1.0),step(vec3(0.0),ray))*max(abs(ray),vec3(.0001));
    vec3 inverse_ray=volume_width/safe_ray;
    vec3 a=-origin*inverse_ray;
    vec3 b=(vec3(1.0)-origin)*inverse_ray;
    vec3 entrance=min(a,b);
    vec3 exit=min(max(a,b),vec3(265.0));
    float near_t=max(0.0,max(entrance.x,max(entrance.y,entrance.z)));
    float far_t=min(exit.x,min(exit.y,exit.z));
    if (far_t<=near_t) return vec4(0.0);
    int count = samples + 6;
    float step_distance=(far_t-near_t)/float(count);
    vec3 result=vec3(0.0);
    float transmit=1.0;
    for (int i=0;i<count;i++) {
        vec3 p=origin+ray*((near_t+(float(i)+.5)*step_distance)/volume_width);
        float shape=texture(measured_density,p).r;
        if (shape>.008) {
            vec3 curl=p*vec3(19.0,8.0,15.0)+wind*.14;
            float folds=texture(grain,curl).r;
            float fibre=texture(grain,curl*2.6+vec3(folds*.20,folds*.12,0.1)).r;
            float pockets=texture(grain,p*7.5+vec3(.3,.84,.17)).r;
            float layer=smoothstep(.24,.70,folds*.70+fibre*.30);
            float density=pow(shape,.94)*mix(.20,1.20,layer)*smoothstep(.1,.53,pockets);
            float shade=texture(measured_density,clamp(p+vec3(-.018,.023,-.014),0.0,1.0)).r;
            float edge=smoothstep(.015,.24,shape-shade);
            float fine=texture(grain,curl+vec3(-.17,.16,-.11)).r;
            float fold_light=smoothstep(-.10,.24,folds-fine);
            vec3 survey_ink=textureLod(survey,vec2(p.x,1.0-p.y),2.0).rgb;
            vec3 color=mix(volume_pigment,max(survey_ink,volume_pigment*.30),.38);
            vec3 bright_edge=mix(volume_pigment,vec3(.61,.79,.93),.48);
            vec3 light=color*(.29+.67*fold_light)+bright_edge*edge*(.62+1.17*fibre);
            float opacity=1.0-exp(-density*step_distance*.090);
            result+=transmit*opacity*light;
            transmit*=1.0-opacity;
            if(transmit<.035)break;
        }
    }
    return vec4(result/max(1.0-transmit,.001),(1.0-transmit));
}

void fragment() {
    vec2 screen = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
    vec3 ray = normalize(view_forward + lens * (view_right * screen.x * aspect + view_up * screen.y));
    vec3 wind=vec3(sin(flow_angle),cos(flow_angle)-1.,sin(2.*flow_angle))*.22;
    vec4 cloud = vec4(0.);
    if (measured_gain > 0.) {
        cloud = measured_cloud(ray,wind);
        cloud.a *= measured_gain;
    }
    // Fade the outer banks through the edge of a measured volume.
    // Only trace both fields in the narrow overlap.
    if (measured_gain >= .48) {
        COLOR=cloud;
    } else {
    // Intersect a finite cylinder containing the meandering luminous bank.
    float a = max(dot(ray.xy, ray.xy), 0.00001);
    float b = dot(eye.xy, ray.xy);
    float disc = b*b - a*(dot(eye.xy,eye.xy)-36.0*36.0);
    float root = sqrt(max(disc,0.0));
    float far_t = min(114.0,(-b+root)/a);
    float near_t = max(0.0,(-b-root)/a);
    vec3 sum = vec3(0.0);
    float transmit = 1.0;
    if (disc > 0.0 && far_t > near_t) {
        // Interleave neighbouring rays rather than exposing evenly spaced
        // slices at grazing angles. Keep the pattern fixed between frames.
        float offset = fract(52.982 * fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
        float stride = (far_t-near_t)/float(samples);
        for (int i=0; i<samples; i++) {
            vec3 p = eye + ray * (near_t + (float(i)+offset)*stride);
            float entry=entrance_z+(p.z-eye.z);
            float cycle=p.z/512.;
            vec2 cross_section = p.xy - center(p.z,entry);
            cross_section.y *= 1.22;
            // The banks change inclination without rotating around the eye. Gaps let
            // distant stars show through, even when looking into a wall.
            float radius = length(cross_section);
            vec2 axis = cross_section/max(radius,0.01);
            float along = phase + .29 * sin(cycle*TAU);
            float ridge_angle = dot(axis,vec2(cos(along),sin(along)));
            float ridges = smoothstep(.28,.91,abs(ridge_angle+.17));
            float open_end = .5-.5*cos(cycle*TAU*4.);
            float inner = 14.0 + 3.2*ridge_angle + 2.1*cos(cycle*TAU*3.+phase) + 6.0*open_end;
            float coarse = noise_at(vec3(p.xy*.013,cycle*7.)+vec3(0.27,0.41,phase)+wind*.48);
            float knot = noise_at(vec3(p.xy*.006,cycle*3.)+vec3(phase,.18,.73));
            float bank = radius-inner-(coarse-.5)*16.0-(knot-.5)*18.;
            float envelope = smoothstep(-7.0,1.0,bank)*(1.0-smoothstep(3.0,11.0,bank))
                *smoothstep(-12.0,10.0,entry);
            if (envelope>0.001) {
                vec3 grain_pos=vec3(p.x*.050+cycle*5.,p.y*.057,cycle*18.);
                float filament=noise_at(grain_pos+vec3(coarse*.31,phase,coarse*.16)+wind);
                float detail=noise_at(grain_pos*3.+vec3(phase,.24,.81)-wind*1.4);
                float density=envelope*smoothstep(6.,24.,length(p-eye))*smoothstep(.28,.76,filament*.62+coarse*.38)*smoothstep(.26,.67,knot+.08*ridges)
                    *(.50+.82*detail);
                float ribbon=noise_at(vec3(.027*p.x+.014*p.y+cycle*3.,.028*p.y+coarse*.24,cycle*8.+phase)+wind*.56);
                float thread=smoothstep(.25,.88,ribbon)*(1.-smoothstep(.12,.31,abs(filament-.52)));
                float strand = exp(-abs(filament + detail*.13 - .54)*26.) * (.34+.66*ribbon);
                float opacity=1.0-exp(-density*stride*(.021+.129*ridges)*(.42+thread+strand));
                float edge=exp(-abs(bank+1.8)*.24);
                float lit=clamp(.40+cross_section.x*.022+cross_section.y*.013+.32*coarse,0.0,1.0);
                vec3 tint=mix(cool_ink,warm_ink,smoothstep(-.72,.8,ridge_angle+.9*(coarse-.5)));
                vec2 survey_uv=.5+.43*sin(vec2(along,p.z*TAU*4./512.)+cross_section*.045+wind.xy);
                vec3 sampled=textureLod(survey,survey_uv,1.8).rgb;
                tint=mix(tint,sqrt(max(sampled,vec3(0.0))),.39);
                vec3 rim_light=mix(vec3(.5,.72,1.),vec3(1.,.67,.46),lit);
                vec3 light=tint*(.16+.82*lit+.85*thread)+rim_light*edge*(.22+.8*lit)*(thread+.85*strand);
                sum+=transmit*opacity*light;
                transmit*=1.0-opacity;
                if (transmit<.025) {break;}
            }
        }
    }
    float banks = (1. - cloud.a) * (1. - smoothstep(0.,.48,measured_gain));
    float opacity = cloud.a + banks * (1. - transmit);
    COLOR=vec4((cloud.rgb * cloud.a + banks * sum)/max(opacity,.001),opacity);
    }
}
