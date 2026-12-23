shader_type spatial;
// Photo-derived displaced cloud surface. Depth and apparent angular scale
// are a presentation reconstruction, not scientific tomography.
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform sampler2D source_image:source_color,filter_linear_mipmap,repeat_disable;
uniform float approach_alpha = 1.0;
uniform bool crest_surface = false;
varying vec2 photo_uv;
varying float eye_depth;
void vertex(){photo_uv=UV;eye_depth=length((MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz);}
void fragment(){
 vec3 photo=texture(source_image,photo_uv).rgb;
 vec2 p=abs(photo_uv*2.-1.);
 vec3 coverage=textureLod(source_image,photo_uv,6.).rgb;
 float l=max(coverage.r,max(coverage.g,coverage.b));
 float rim=pow(pow(p.x,3.1)+pow(p.y,3.1),1.0/3.1);
 float edge=1.0-smoothstep(.54+.12*l,1.01,rim);
 ALBEDO=photo;
 if (crest_surface) {
    float cloud=smoothstep(-.04,.20,coverage.r-coverage.b);
    float border=smoothstep(0.,.08,photo_uv.x)*smoothstep(0.,.08,1.-photo_uv.x)*smoothstep(0.,.09,1.-photo_uv.y);
    float feather=smoothstep(0.,.18,UV2.y)*(1.-smoothstep(30.,72.,eye_depth));
    ALPHA=approach_alpha*cloud*border*smoothstep(3.,14.,eye_depth)*feather*.55;
 } else {
    ALPHA=approach_alpha*edge*smoothstep(.012,.15,l);
 }
}
