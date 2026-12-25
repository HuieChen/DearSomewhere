shader_type canvas_item;
render_mode unshaded, blend_disabled;

// All distances use the selected nebula's local frame. Positive z leads
// toward the photograph. The camera, stars and fog share this space.
uniform sampler3D grain : filter_linear, repeat_enable;
uniform vec3 eye;
uniform float flow_angle;
uniform int samples = 64;
uniform sampler2D survey : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 view_right;
uniform vec3 view_up;
uniform vec3 view_forward;
uniform float lens;
uniform float aspect;
uniform sampler3D measured_density : filter_linear, repeat_disable;
uniform vec3 volume_center;
uniform float volume_width;
uniform vec3 volume_pigment;
uniform float measured_gain = 0.0;
uniform bool filament_core = false;
uniform bool m57 = false;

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
        float distance_in=near_t+(float(i)+.5)*step_distance;
        vec3 p=origin+ray*(distance_in/volume_width);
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
            // In the Crab's central cavity the observer is within the
            // radiating layer. Leave room to see its far wall and strands.
            if (filament_core) {
                float strand=1.-smoothstep(.01,.105,abs(fibre+.54*folds-.83));
                light=light*.52+vec3(.26,.16,.08)*strand*edge;
                density*=smoothstep(2.,21.,distance_in)*(.18+.50*strand);
            }
            float opacity=1.0-exp(-density*step_distance*.090);
            result+=transmit*opacity*light;
            transmit*=1.0-opacity;
            if(transmit<.035)break;
        }
    }
    return vec4(result/max(1.0-transmit,.001),(1.0-transmit));
}

// A chart describes an axis and a feature centre in the plane of the sky.
// Each depth region contains an entire formation. Evaluate in world space,
// including the far side, so backing up and looking around retrace the field.
uniform int family;
uniform vec2 axis;
uniform vec2 anchor;
uniform float flattening;
uniform float features;
uniform float aspect_photo;
uniform vec3 mineral;
uniform vec3 ion;
uniform float phase;

float band(float distance_to_ridge, float width) {
    float u = distance_to_ridge / width;
    return max(0., 1. - u*u);
}

// R: matter, G: ionisation front, B: mix of local pigments, A: obscuration.
vec4 formation(vec3 q, float curl, float knot, float warp) {
    float x=q.x, y=q.y, z=q.z;
    float f=flattening;
    float s=features;
    float d, w;
    float colour=.5+.56*y+.22*z;
    float shadow=.07;
    float scale=1.;
    if(family==0) {
        // Tapering columns. Their heads erode at different heights.
        float u=y*s*.31+.19*x+.17*warp;
        float column=floor(u+.5);
        float cap=.31+.33*cos(2.36*column+phase)+.16*warp;
        float core=(u-column)*3.1;
        float front=z*1.65+.49*sin(column*3.48+phase)+.35*x;
        d=length(vec3(core,front,max(x-cap,0.)*4.))-.52+.27*x;
        w=.36+f*.37;
        colour=.85-.63*x-.43*d;
        shadow=.76*(1.-smoothstep(-.55,.08,d));
    } else if(family==1) {
        // A long escarpment with a lower neighbouring ridge.
        float crest=-.21+.18*cos(s*x+.93*z)+.14*sin(2.8*x-4.*z+phase);
        d=y-crest-.15*warp+.17*z*z;
        w=.20+.35*f;
        scale=.54+.46*cos(6.3*z-1.2*x);
        shadow=.67*(1.-smoothstep(-.4,.0,d));
        colour=.49+1.96*d;
    } else if(family==2) {
        // Shock filaments intersect at different depths around the core.
        float a=sin(s*(x*.68+y*.84)+z*1.5+warp);
        float b=sin(s*(x*.72-y*.56)-z*1.9+curl*2.1+phase);
        d=min(abs(a),abs(b))-.07;
        w=.20+.11*f;
        colour=smoothstep(.02,.93,length(q.xy)+.31*z);
        scale=(.83+.39*knot)*(.41+.86*band(length(q)-.68,.29));
    } else if(family==3) {
        // Long folded curtains of shocked gas, seen edge-on.
        d=y+.33*sin(2.8*x+1.63*z+phase)+.48*z+.11*cos(s*1.2*x-z);
        w=f*.43+.11;
        colour=.44+2.9*d;
        scale=.75+.25*sin(z*9.+x*3.+phase);
    } else if(family==4 || family==6 || family==8) {
        // Broken remnant, swept bubble, or a nursery around a stellar knot.
        vec3 shell=vec3(x,y/(.48+.61*f),z*.94);
        d=length(shell)-.74;
        w=.15;
        colour=.25+.85*shell.x+.33*shell.y;
        if(family==4) {
            d+=.09*sin(s*x+warp)*cos(s*y+z*5.);
            scale=.25+smoothstep(-.16,.23,knot+curl);
            w=.26;
        } else if(family==6) {
            float lobe=length(shell-vec3(.67,.43,-.26))-.26-.035*s;
            d=min(d,lobe);
            colour=.38+1.5*d+.38*y;
        } else {
            d+=.15*sin(3.*y+x*s)+.32*warp;
            w=.38;
            scale=.48+.44*smoothstep(-.55,.0,curl+warp);
            colour=.83-.84*length(shell.xy);
        }
    } else if(family==5) {
        // Tilted nested tori with a true opening, not an infinite cylinder.
        float r=length(vec2(x,y/f));
        float plane=z+.34*x+.21*y;
        float outer=length(vec2(r-.76,plane*1.13))-.145;
        float inner=length(vec2(r-.48,plane*.87-.25+.16*y))-.098;
        d=min(outer,inner+.045);
        w=.16;
        colour=1.-smoothstep(.55,.88,r);
        scale=.87+.18*sin((plane-r)*s*4.);
    } else if(family==7 || family==10) {
        // Opposed lobes pinch at a waist. Reflection fans open on one side.
        float along=family==7 ? abs(x) : x+.26;
        float mouth=.08+(.18+.74*f)*max(0.,along);
        float off=y+.09*warp-.13*sin(3.*x+phase);
        d=length(vec2(off,z*.73+.39*x)) - mouth;
        w=.142+.12*f;
        if(family==10) scale=smoothstep(-.13,.2,along);
        colour=.38+.57*x+1.5*d;
        scale*=.78+.22*sin((mouth+off)*s*4.+phase);
        shadow=.6*(1.-smoothstep(.02,.24,abs(along)));
    } else {
        // Back-lit lanes cut into the luminous gas of reflection nebulae.
        float lane=y+.22*sin(x*4.+z*2.+phase)-.32*z;
        d=abs(lane)-.14-.26*f;
        shadow=.98*(1.-smoothstep(-.10,.02,d));
        w=.35;
        colour=.34+.61*lane;
    }
    float surface=d+curl*w*1.28;
    float matter=band(surface,w*1.35);
    float front=band(surface-w*.41,w*.25);
    float gas=band(surface-.17,w*2.1);
    return vec4((matter+.11*gas)*scale,front,clamp(colour+knot*.51,0.,1.),shadow);
}

vec4 drift_cloud(vec3 ray,vec3 wind,vec2 pixel) {
    float reach=396.;
    float spacing=201.+32.*sin(phase+flattening*3.)+features*3.;
    // Use a spatially scrambled, time-independent sequence. Adjacent rays
    // take complementary samples in each 2x2 quad without a diagonal lattice.
    vec3 hash=fract(floor(pixel.xyx*.5)*vec3(.1031,.1030,.0973));
    hash+=dot(hash,hash.yzx+33.33);
    float shift=fract((hash.x+hash.y)*hash.z);
    vec2 parity=mod(floor(pixel),2.);
    float offset=fract(shift+.5*abs(parity.x-parity.y)+.25*parity.y);
    vec3 sum=vec3(0.);
    float transmit=1.;
    vec3 seed=vec3(phase*.43,phase*.13,.73);
    for(int i=0; i<samples; i++){
        float t=(float(i)+.5+(offset-.5)*.92)/float(samples);
        float depth=8.+reach*t*(.36+.64*t);
        float step_size=reach*(.36+1.28*t)/float(samples);
        vec3 p=eye+ray*depth;
        if(p.z<86.) continue;
        // A bounded floating camera is independent from this unwrapped
        // coordinate. The next cloud comes into view before the near one ends.
        float slice=(p.z-226.)/spacing;
        float cell=floor(slice+.5);
        float z=(slice-cell)*2.;
        float seed_angle=phase+cell*2.399963;
        vec2 centre=vec2(anchor.x-.5,.5-anchor.y)*108.
            +vec2(24.*sin(seed_angle*.89),16.*cos(seed_angle*1.71));
        float radius=71.+18.*cos(phase+cell*1.56);
        vec2 lateral=(p.xy-centre)/radius;
        float edge=dot(lateral,lateral);
        if(edge>3.8) continue;
        vec2 facing=vec2(dot(lateral,axis),dot(lateral,vec2(-axis.y,axis.x)));
        float skew=.32*sin(seed_angle+z*.6);
        vec2 local=facing+skew*vec2(-facing.y,facing.x);
        float coarse=noise_at(p*.0057+seed+wind*.12)-.5;
        float knot=noise_at(p*.014+seed*.35+coarse*.41+wind*.22)-.5;
        float curl=coarse+.53*knot;
        float warp=coarse*1.95+knot*.58;
        float scale=1.+.29*sin(1.13*seed_angle);
        vec3 q=vec3(local*vec2(scale,1.08-.22*cos(seed_angle))+
            vec2(.23*coarse+.21*z*sin(phase+cell),.18*knot),z+.19*coarse);
        vec4 mass=formation(q,curl,knot,warp);
        // Dissolve the two ends of each body before changing local basis.
        // Fine interstellar material continues through the gap.
        float body=(1.-smoothstep(.68,1.,abs(z)))*(1.-smoothstep(.75,3.8,edge));
        float wisps=.036*smoothstep(.02,.29,coarse+.7*knot);
        float weight=body*(mass.r+.75*mass.a)+wisps;
        if(weight<.002)continue;
        vec3 field=p*vec3(.026,.029,.021)+seed+vec3(coarse,knot,curl)*.34+wind*.34;
        float fibre=noise_at(field);
        float grit=noise_at(field*3.71+fibre*.26-wind*.43);
        float density=smoothstep(.28,.81,fibre+.72*knot+.64*coarse)*(.26+1.43*grit);
        float lace=exp(-abs(fibre+.37*knot+.18*grit-.58)*32.);
        // Sample the actual selected survey at the *material* coordinates,
        // including depth. There is no second camera-facing photographic layer.
        vec2 uv=anchor+(lateral+vec2(.21*z+curl*.33,.29*z+knot*.22))*vec2(.37,-.37*aspect_photo);
        uv=.5+.475*sin((uv-.5)*2.24);
        vec3 texel=textureLod(survey,uv,1.9+1.9*t).rgb;
        float value=max(texel.r,max(texel.g,texel.b));
        float cover=weight*(density+.32*lace+.02)*(.37+.86*value);
        cover*=smoothstep(8.,29.,depth)*(1.-smoothstep(247.,399.,depth))*smoothstep(86.,145.,p.z);
        float alpha=1.-exp(-cover*step_size*.021);
        float key=clamp(.57+.53*coarse+.44*knot+.20*q.y,0.,1.);
        vec3 pigment=mix(mineral,ion,mass.b);
        vec3 tint=mix(pigment,texel/max(.13,value),.31);
        tint=tint*tint*vec3(.94,.97,1.)+vec3(.025,.048,.105);
        float vein=band(grit+.48*knot+.28*coarse-.60,.078);
        vec3 light=tint*(.10+key*.29+.56*value)
            +mix(tint,vec3(1.),.25)*(.16+key)*(mass.g*.95+lace*.42+vein*.21);
        if(m57) {
            // Follow the local torus, not screen radius. On the return pass
            // the gold knots stay between the cyan interior and red skirt.
            float rim=length(vec2(q.x,q.y/flattening))+.075*curl;
            vec3 shell=mix(ion,vec3(1.,.84,.42),smoothstep(.49,.71,rim));
            shell=mix(shell,mineral,smoothstep(.71,.88,rim));
            light=mix(light,shell*(.35+.49*value+.27*key+.36*vein+.47*mass.g),.77);
        }
        // A narrow lit edge is easier to distinguish against the cool,
        // more distant strata than another uniformly luminous fog bank.
        light+=mix(mineral,ion,smoothstep(.28,.72,1.-mass.b))*(.06+.38*vein)*mass.g;
        light=mix(light,light*vec3(.71,.85,1.18),smoothstep(80.,370.,depth));
        light*=1.-.96*mass.a;
        sum+=transmit*alpha*light;
        transmit*=1.-alpha;
        if(transmit<.028)break;
    }
    return vec4(sum/max(.001,1.-transmit),1.-transmit);
}

void fragment() {
    vec2 screen = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
    vec3 ray = normalize(view_forward + lens * (view_right * screen.x * aspect + view_up * screen.y));
    vec3 wind=vec3(sin(flow_angle),cos(flow_angle)-1.,sin(2.*flow_angle))*.22;
    vec4 cloud=vec4(0.);
    if(measured_gain>.0){
        cloud=measured_cloud(ray,wind);
        cloud.a*=measured_gain;
    }
    // The science volume stays in front while the following field emerges.
    vec4 field=drift_cloud(ray,wind,FRAGCOORD.xy);
    float behind=field.a*(1.-cloud.a)*(1.-measured_gain*.68);
    float opacity=cloud.a+behind;
    COLOR=vec4((cloud.rgb*cloud.a+field.rgb*behind)/max(opacity,.001),opacity);
}
