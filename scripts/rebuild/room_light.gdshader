shader_type canvas_item;
render_mode unshaded;

// Select the authored pigments, never a rectangle over the painting.
uniform bool postal_windows = false;
uniform bool sorting_window = false;
uniform bool harbor_window = false;
uniform bool loft_windows = false;
uniform vec4 bulb_a;
uniform vec4 bulb_b;
uniform vec4 room_tint : source_color = vec4(1.0);
uniform vec4 sky_tint : source_color = vec4(1.0);
uniform float lamps : hint_range(0, 1);
uniform vec2 daylight_dim = vec2(0.0);
uniform float counter_y = -1.0;
uniform bool candle_at_right = false;
uniform bool window_backlight = false;
uniform vec2 figure_size = vec2(1.0);
varying vec2 figure_uv;

void vertex() {
    // Atlas crops and whole textures have different UVs at the same chair.
    figure_uv = VERTEX / figure_size;
}

// Soft locality prevents matching the same colours elsewhere in the room.
// The falloff crosses opaque wood or plaster, not the edge of the glass.
float nearby(vec2 p, vec2 center, vec2 radius) {
    return 1.0 - smoothstep(0.69, 1.0, length((p - center) / radius));
}

// A rounded falloff inside the surrounding wood keeps similarly coloured
// mail and wall panels outside the glass treatment. Ink defines the edge.
float glazing(vec2 p, vec2 center, vec2 radius) {
    vec2 d = (p-center)/radius;
    d *= d;
    return 1.0-smoothstep(1.02,1.72,dot(d,d));
}

float postal_sky(vec2 p, vec3 ink) {
    // The two rooms share a single 5120 x 1440 atlas. The entrance has
    // green muntins, the desk has a striped awning, a chair and stationery.
    float haze = smoothstep(.48,.57,ink.g);
    float counter = glazing(p,vec2(.2635,.333),vec2(.102,.207));
    float trim = smoothstep(.023,.048,ink.g-ink.b) * smoothstep(.035,.085,ink.b-ink.r);
    counter *= (1.0-trim) * smoothstep(.49,.56,ink.g) * smoothstep(.475,.59,ink.b);
    counter *= smoothstep(-.17,-.11,ink.b-ink.r);
    float door = glazing(p,vec2(.0795,.357),vec2(.049,.138));
    door *= smoothstep(.475,.515,ink.b) * smoothstep(.45,.53,ink.g);
    // The workroom sky extends up beside the awning. Keep the painted
    // brass supports, burnt sienna chair and ivory book stack in warm light.
    float desk = glazing(p, vec2(.738,.411), vec2(.128,.247));
    float horizon = smoothstep(.496,.586,ink.b) * smoothstep(-.089,-.028,ink.g-ink.r);
    float books = nearby(p,vec2(.701,.57),vec2(.042,.054)) *
                  smoothstep(.765,.82,ink.g) * smoothstep(.025,.051,ink.g-ink.r);
    desk *= horizon * haze * (1.0-books);
    return max(counter,max(door,desk));
}

float loft_sky(vec2 p, vec3 ink) {
    // The window is unprinted white behind the dreamcatcher and desk lamp.
    float white = smoothstep(.51,.97,min(ink.r,min(ink.g,ink.b)));
    float glass = nearby(p,vec2(.513,.127),vec2(.112,.184)) * white;
    glass *= 1.0-smoothstep(.018,.105,ink.r-ink.b);
    float skylight = nearby(p,vec2(.092,.015),vec2(.095,.121)) *
                     smoothstep(.075,.145,ink.b-ink.r);
    return max(glass,skylight);
}

float ellipse(vec2 p, vec4 bulb, float spread) {
    vec2 radius = max(bulb.zw*spread,vec2(0.0001));
    return 1.0-smoothstep(0.65,1.0,length((p-bulb.xy)/radius));
}
void fragment() {
    vec3 ink = COLOR.rgb;
    float glass = 0.0;
    if (postal_windows) { glass = postal_sky(UV,ink); }
    if (loft_windows) { glass = loft_sky(UV,ink); }
    vec2 bulbs = vec2(ellipse(UV,bulb_a,1.0),ellipse(UV,bulb_b,1.0));
    float source = max(bulbs.x,bulbs.y);
    float pool = max(ellipse(UV,bulb_a,5.5),ellipse(UV,bulb_b,5.5));
    // Distant light lifts toward the horizon, including on the blank loft sky.
    float height = loft_windows ? smoothstep(.03,.22,UV.y) : smoothstep(.15,.58,UV.y);
    if (harbor_window) {
        // Paint coordinates from the 2528 x 1685 shop, including the
        // straight jamb below each drape and the witch hat on the sill.
        vec2 p = UV * vec2(2528.,1685.);
        float y = clamp(p.y-157.,0.,360.);
        float west = max(824.0,909.8-.144*y-.000286*y*y);
        float east = min(1509.0,1428.5+.109*y+.000449*y*y);
        west = max(824.,west-4.2*smoothstep(80.,220.,y));
        west = max(west,844.0 + clamp(p.y-781.,0.,83.)*.81 - max(0.,p.y-864.)*.31 - 80.*(1.-smoothstep(778.,787.,p.y)));
        // Use a one-texel transition inside the timber. A broad feather
        // here leaves two strips of blue daylight along the window.
        float edge = min(min(p.x-west,east-p.x),min(p.y-156.,915.-p.y));
        glass = smoothstep(-2.5,.3,edge);
    }
    if (sorting_window) {
        // The counter is a separate painting. Its sea view is framed by
        // two green mullions and a sill, so the panorama UVs do not apply.
        vec2 jamb = smoothstep(vec2(.352,.762),vec2(.355,.765),UV.xx);
        glass = (jamb.x-jamb.y)*(1.0-smoothstep(.096,.100,UV.y));
        height = smoothstep(.015,.11,UV.y);
    }
    vec3 sky = mix(sky_tint.rgb,room_tint.rgb,height*.26);
    vec3 lit = ink * mix(room_tint.rgb,sky,glass);
    // Reuse the star's painted silhouette. Its saturated yellow pigment
    // separates the blades from the beige wall and the mirror below.
    float star_area = loft_windows ? nearby(UV,vec2(.730,.139),vec2(.117,.179)) : 0.0;
    float yellow_paint = smoothstep(0.32,0.53,ink.g-ink.b) *
                         smoothstep(0.67,0.83,ink.r);
    float star = star_area * yellow_paint;
    vec2 dim = bulbs * daylight_dim;
    lit *= 1.0-max(dim.x,dim.y)*(1.0-lamps)*0.22;
    lit = mix(lit,ink*vec3(1.05,0.88,0.66),lamps*pool*(1.0-glass)*0.58);
    lit += lamps*source*vec3(0.28,0.19,0.065);
    lit = mix(lit, min(ink*vec3(1.08,1.08,1.08)+vec3(.04,.036,.008),vec3(1.0)),star*lamps);
    if (counter_y >= 0.0) {
        // Shade only the last few centimetres of the figure behind the lip.
        // Keep the original ink, silhouette and dialogue visibility intact.
        float contact = smoothstep(counter_y-.135, counter_y+.012, figure_uv.y);
        lit *= mix(vec3(1.0), vec3(.84,.80,.78), contact);
        if (candle_at_right) {
            vec2 from_wick = (figure_uv-vec2(1.12,counter_y-.08))*vec2(.91,1.64);
            float bounce = 1.0-smoothstep(.12,.94,length(from_wick));
            lit = mix(lit,ink*vec3(1.08,.86,.62),bounce*(.12+.49*lamps));
        }
        if (window_backlight) {
            float skylight = (1.0-smoothstep(.04,.44,figure_uv.y))*(1.0-lamps);
            lit = mix(lit, vec3(.72,.84,.87),.065*skylight);
            lit *= mix(vec3(.99,.96,.92),vec3(1.0),skylight);
        }
    }
    COLOR.rgb = min(lit,vec3(1.0));
}
